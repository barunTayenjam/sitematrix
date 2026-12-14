'use strict';

// Exhaustive, persistent HTTP audit of the LOCAL WordPress site only.
// Fetches every sitemap URL, parses rendered HTML, appends findings to CSV,
// and checkpoints progress so an interrupted run can resume.
// Usage: node audit-http.js [--limit N]

const fs = require('fs');
const path = require('path');
const axios = require('axios');
const cheerio = require('cheerio');
const pLimit = require('p-limit');
const { createObjectCsvWriter } = require('csv-writer');

const BASE = (process.env.AUDIT_ORIGIN || 'http://192.168.31.207:8203').replace(/\/$/, '');
const TIMEOUT = parseInt(process.env.AUDIT_TIMEOUT_MS, 10) || 15000;
const CONCURRENCY = parseInt(process.env.AUDIT_CONCURRENCY, 10) || 5;
const MAX_RETRIES = 2;
const UA = 'Mozilla/5.0 (compatible; LocalTagLinkAudit/1.0)';

const DIR = __dirname;
const PROGRESS_PATH = path.join(DIR, 'http-progress.json');
const CSV_PATH = path.join(DIR, 'tag-links-http.csv');
const limitArg = process.argv.indexOf('--limit');
const LIMIT = limitArg === -1 ? 0 : parseInt(process.argv[limitArg + 1], 10) || 20;

function loadProgress() {
  try {
    const p = JSON.parse(fs.readFileSync(PROGRESS_PATH, 'utf8'));
    return {
      processed: new Set((p.processed || []).filter((u) => typeof u === 'string')),
      failed: new Set((p.failed || []).filter((u) => typeof u === 'string')),
    };
  } catch (_) {
    return { processed: new Set(), failed: new Set() };
  }
}

function saveProgress(progress) {
  fs.writeFileSync(PROGRESS_PATH, JSON.stringify({
    processed: [...progress.processed],
    failed: [...progress.failed],
  }));
}

async function get(url, retries = MAX_RETRIES) {
  let lastErr;
  for (let attempt = 0; attempt <= retries; attempt++) {
    try {
      const res = await axios.get(url, {
        timeout: TIMEOUT,
        headers: { 'User-Agent': UA },
        maxRedirects: 5,
      });
      if (res.status !== 200) throw new Error(`HTTP ${res.status}`);
      return String(res.data);
    } catch (err) {
      lastErr = err;
      if (err.response && err.response.status >= 400 && err.response.status < 500) break;
      if (attempt < retries) await new Promise((r) => setTimeout(r, 400 * (attempt + 1)));
    }
  }
  throw lastErr || new Error('unknown fetch error');
}

function normalize(href, sourceUrl) {
  let u;
  try { u = new URL(href, sourceUrl); } catch (_) { return null; }
  const host = u.hostname.toLowerCase();
  const baseHost = new URL(BASE).hostname.toLowerCase();
  if (host !== baseHost && host !== 'grazitti.com' && !host.endsWith('.grazitti.com')) return null;
  if (!/\/tag\/[^/]+\/?$/.test(u.pathname)) return null;
  return { tagUrl: new URL(u.pathname + u.search, BASE).href, pathname: u.pathname };
}

function contextFor($, el) {
  const classes = [];
  let n = el;
  for (let i = 0; i < 7 && n && n.type === 'tag'; i++) {
    const c = $(n).attr('class');
    if (c) classes.push(c.trim());
    n = n.parent;
  }
  const joined = classes.join(' ').toLowerCase();
  if (joined.includes('nt-blog-tags')) return 'excluded:blog-faq-tag-button';
  if (/nav|menu/.test(joined)) return 'navigation';
  if (/sidebar|widget/.test(joined)) return 'widget-or-sidebar';
  if (/footer/.test(joined)) return 'footer';
  if (/tagcloud|tag-cloud/.test(joined)) return 'tag-cloud';
  return 'content-or-other';
}

function extract(sourceUrl, body) {
  const $ = cheerio.load(body);
  const rows = [];
  $('a[href]').each((_, el) => {
    const parsed = normalize($(el).attr('href') || '', sourceUrl);
    if (!parsed) return;
    rows.push({
      source_url: sourceUrl,
      tag_url: parsed.tagUrl,
      anchor_text: $(el).text().replace(/\s+/g, ' ').trim().slice(0, 160),
      context: contextFor($, el),
      container_classes: ($(el).parent().attr('class') || '').slice(0, 160),
    });
  });
  return rows;
}

async function main() {
  // Sanity: never crawl anything but the local host.
  if (!/^http:\/\/(127\.0\.0\.1|localhost|192\.168\.\d+\.\d+):\d+$/.test(BASE)) {
    throw new Error(`Refusing to crawl non-local origin: ${BASE}`);
  }
  await get(`${BASE}/`); // fail fast if local site is down

  const urls = new Set();
  const index = await get(`${BASE}/sitemap.xml`);
  const $i = cheerio.load(index, { xmlMode: true });
  const sitemaps = [];
  $i('sitemap > loc').each((_, el) => {
    const raw = $i(el).text().replace(/^<!\[CDATA\[|\]\]>$/g, '').trim();
    if (raw.startsWith(BASE)) sitemaps.push(raw);
  });
  for (const sm of sitemaps) {
    const xml = await get(sm);
    const $$ = cheerio.load(xml, { xmlMode: true });
    $$('url > loc').each((_, el) => {
      const raw = $$(el).text().replace(/^<!\[CDATA\[|\]\]>$/g, '').trim();
      if (raw.startsWith(BASE)) urls.add(raw);
    });
    console.error(`sitemap ${sm.split('/').pop()}: ${urls.size} cumulative URLs`);
  }

  const progress = loadProgress();
  let targets = [...urls].filter((u) => !progress.processed.has(u));
  if (LIMIT) targets = targets.slice(0, LIMIT);
  console.error(`targets=${targets.length} already_processed=${progress.processed.size} failed_last_run=${progress.failed.size}`);

  const writer = createObjectCsvWriter({
    path: CSV_PATH,
    header: [
      { id: 'source_url', title: 'source_url' },
      { id: 'tag_url', title: 'tag_url' },
      { id: 'anchor_text', title: 'anchor_text' },
      { id: 'context', title: 'context' },
      { id: 'container_classes', title: 'container_classes' },
    ],
    append: fs.existsSync(CSV_PATH) && fs.statSync(CSV_PATH).size > 0,
  });

  // Buffer rows per page; flush via a single writer at the end of each page is
  // expensive, so accumulate and flush every 25 pages while checkpointing.
  let pending = [];
  let processedThisRun = 0;
  let failuresThisRun = 0;
  const limiter = pLimit(CONCURRENCY);
  const started = Date.now();

  const tasks = targets.map((url) => limiter(async () => {
    try {
      const body = await get(url);
      pending.push(...extract(url, body));
      progress.processed.add(url);
      progress.failed.delete(url);
      processedThisRun++;
    } catch (err) {
      progress.failed.add(url);
      failuresThisRun++;
      console.error(`FAIL ${url}: ${err.message}`);
    } finally {
      if (processedThisRun + failuresThisRun > 0 && (processedThisRun + failuresThisRun) % 25 === 0) {
        saveProgress(progress);
        await writer.writeRecords(pending);
        pending = [];
      }
    }
  }));
  await Promise.all(tasks);
  if (pending.length) await writer.writeRecords(pending);
  saveProgress(progress);

  const remaining = [...urls].filter((u) => !progress.processed.has(u));
  console.log(JSON.stringify({
    origin: BASE,
    total_sitemap_urls: urls.size,
    fetched_this_run: processedThisRun,
    failed_this_run: failuresThisRun,
    total_processed: progress.processed.size,
    remaining: remaining.length,
    duration_sec: Math.round((Date.now() - started) / 1000),
    csv: CSV_PATH,
  }, null, 2));
}

main().catch((err) => { console.error(err.stack || err.message); process.exitCode = 1; });
