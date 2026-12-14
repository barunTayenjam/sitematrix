'use strict';

// Tag-link source audit for grazitti.com.
// House stack: axios + cheerio + p-limit + csv-writer (see web-scraping-at-scale).
// Usage: node audit.js --limit 20 | node audit.js

const fs = require('fs');
const path = require('path');
const axios = require('axios');
const cheerio = require('cheerio');
const pLimit = require('p-limit');
const { createObjectCsvWriter } = require('csv-writer');

const ORIGIN = (process.env.AUDIT_ORIGIN || 'https://www.grazitti.com').replace(/\/$/, '');
const LOCAL_HOST = new URL(ORIGIN).hostname;
const TIMEOUT = 5000;
const CONCURRENCY = parseInt(process.env.AUDIT_CONCURRENCY, 10) || 5;
const DELAY_BETWEEN_REQUESTS = parseInt(process.env.AUDIT_DELAY_MS, 10) || 200;
const MAX_RETRIES = 2;
const UA = 'Mozilla/5.0 (compatible; TagLinkAudit/1.0; +https://www.grazitti.com/)';

const OUT_DIR = __dirname;
const limitArg = process.argv.indexOf('--limit');
const LIMIT = limitArg === -1 ? 0 : parseInt(process.argv[limitArg + 1], 10) || 20;

const rateLimiters = new Map();

function politeGet(url) {
  const host = new URL(url).hostname;
  if (!rateLimiters.has(host)) {
    rateLimiters.set(host, { lastRequest: 0, queue: Promise.resolve() });
  }
  const limiter = rateLimiters.get(host);
  // Chain only the spacing step, not the request itself, so requests can overlap.
  const spaced = limiter.queue.then(async () => {
    const elapsed = Date.now() - limiter.lastRequest;
    if (elapsed < DELAY_BETWEEN_REQUESTS) {
      await new Promise((r) => setTimeout(r, DELAY_BETWEEN_REQUESTS - elapsed));
    }
    limiter.lastRequest = Date.now();
  });
  limiter.queue = spaced.catch(() => {});
  const scheduled = spaced.then(async () => {
    let lastErr;
    for (let attempt = 0; attempt <= MAX_RETRIES; attempt++) {
      try {
        const res = await axios.get(url, {
          timeout: TIMEOUT,
          headers: { 'User-Agent': UA, Accept: 'text/html,application/xhtml+xml' },
          maxRedirects: 5,
        });
        return { status: res.status, body: res.data, finalUrl: res.request?.res?.responseUrl || url };
      } catch (err) {
        lastErr = err;
        if (err.response && err.response.status >= 400) break;
        if (attempt < MAX_RETRIES) await new Promise((r) => setTimeout(r, 300 * (attempt + 1)));
      }
    }
    return { status: lastErr?.response?.status || 0, body: '', error: lastErr?.message || 'unknown' };
  });
  return scheduled;
}

async function getSitemapUrls() {
  const index = await politeGet(`${ORIGIN}/sitemap.xml`);
  if (!index.body) throw new Error(`sitemap.xml failed: ${index.status} ${index.error || ''}`);
  const $ = cheerio.load(index.body, { xmlMode: true });
  const sitemaps = [];
  $('sitemap > loc').each((_, el) => {
    const raw = $(el).text().replace(/^<!\[CDATA\[|\]\]>$/g, '').trim();
    if (raw.startsWith(ORIGIN)) sitemaps.push(raw);
  });
  const urls = [];
  for (const sm of sitemaps) {
    const res = await politeGet(sm);
    if (!res.body) {
      console.error(`WARN sitemap failed: ${sm} (${res.status})`);
      continue;
    }
    const $$ = cheerio.load(res.body, { xmlMode: true });
    $$('url > loc').each((_, el) => {
      const raw = $$(el).text().replace(/^<!\[CDATA\[|\]\]>$/g, '').trim();
      if (raw.startsWith(ORIGIN)) urls.push(raw);
    });
    console.error(`sitemap ${sm.split('/').pop()}: ${urls.length} cumulative URLs`);
  }
  return [...new Set(urls)];
}

function contextFor($, el) {
  const classes = [];
  let node = el;
  for (let i = 0; i < 6 && node && node.type === 'tag'; i++) {
    const cls = $(node).attr('class');
    if (cls) classes.push(cls.trim());
    node = node.parent;
  }
  const joined = classes.join(' ').toLowerCase();
  if (joined.includes('nt-blog-tags')) return 'excluded:blog-faq-tag-button';
  if (/nav|menu/.test(joined)) return 'navigation';
  if (/sidebar|widget/.test(joined)) return 'widget-or-sidebar';
  if (/footer/.test(joined)) return 'footer';
  if (/tagcloud|tag-cloud|tag-list/.test(joined)) return 'tag-cloud';
  if (/entry-content|post-content|content|article/.test(joined)) return 'content';
  return joined ? `other:${classes[0].slice(0, 60)}` : 'bare-link';
}

function extractLinks(sourceUrl, body) {
  const $ = cheerio.load(body);
  const rows = [];
  $('a[href]').each((_, el) => {
    const href = $(el).attr('href') || '';
    let resolved;
    try {
      resolved = new URL(href, sourceUrl).href;
    } catch (_) {
      return;
    }
    const targetHost = new URL(resolved).hostname.toLowerCase();
    const isTagHost = targetHost === LOCAL_HOST || targetHost === 'grazitti.com' || targetHost.endsWith('.grazitti.com');
    if (!isTagHost) return;
    let pathname;
    try {
      pathname = new URL(resolved).pathname;
    } catch (_) {
      return;
    }
    if (!/\/tag\/[^/]+\/?$/.test(pathname)) return;
    rows.push({
      source_url: sourceUrl,
      tag_url: resolved,
      anchor_text: $(el).text().replace(/\s+/g, ' ').trim().slice(0, 160),
      context: contextFor($, el),
      container_classes: ($(el).parent().attr('class') || '').slice(0, 160),
    });
  });
  return rows;
}

async function main() {
  const urls = await getSitemapUrls();
  const targets = LIMIT ? urls.slice(0, LIMIT) : urls;
  console.error(`Crawling ${targets.length} URLs (limit=${LIMIT || 'none'})`);

  const limit = pLimit(CONCURRENCY);
  const results = [];
  let done = 0;
  let failed = 0;
  const started = Date.now();

  const tasks = targets.map((url) => limit(async () => {
    try {
      const res = await politeGet(url);
      if (res.status !== 200 || !res.body) {
        failed++;
        results.push({ source_url: url, tag_url: '', anchor_text: '', context: `FETCH_${res.status || 'ERR'}: ${res.error || ''}`.slice(0, 160), container_classes: '' });
        return;
      }
      for (const row of extractLinks(url, res.body)) results.push(row);
    } catch (err) {
      failed++;
      results.push({ source_url: url, tag_url: '', anchor_text: '', context: `ERROR: ${err.message}`.slice(0, 160), container_classes: '' });
    } finally {
      done++;
      if (done % 100 === 0) console.error(`progress ${done}/${targets.length}`);
    }
  }));
  await Promise.all(tasks);

  const suffix = `${LOCAL_HOST.replace(/[^a-z0-9]/gi, '-')}${LIMIT ? `-limit-${LIMIT}` : '-full'}`;
  const csvPath = path.join(OUT_DIR, `tag-links-${suffix}.csv`);
  const writer = createObjectCsvWriter({
    path: csvPath,
    header: [
      { id: 'source_url', title: 'source_url' },
      { id: 'tag_url', title: 'tag_url' },
      { id: 'anchor_text', title: 'anchor_text' },
      { id: 'context', title: 'context' },
      { id: 'container_classes', title: 'container_classes' },
    ],
  });
  await writer.writeRecords(results);

  const linkRows = results.filter((r) => r.tag_url);
  const included = linkRows.filter((r) => !r.context.startsWith('excluded:'));
  const bySource = new Map();
  for (const r of included) {
    if (!bySource.has(r.source_url)) bySource.set(r.source_url, []);
    bySource.get(r.source_url).push(r);
  }
  const byContext = {};
  for (const r of linkRows) byContext[r.context] = (byContext[r.context] || 0) + 1;

  console.log(JSON.stringify({
    urls_attempted: targets.length,
    urls_failed: failed,
    duration_sec: Math.round((Date.now() - started) / 1000),
    total_tag_links: linkRows.length,
    excluded_blog_faq_tag_button: linkRows.length - included.length,
    non_excluded_tag_links: included.length,
    source_pages_with_non_excluded_links: bySource.size,
    by_context: byContext,
    sample_non_excluded: [...bySource.entries()].slice(0, 15).map(([src, rows]) => ({ source: src, links: rows.map((r) => r.tag_url) })),
    csv: csvPath,
  }, null, 2));
}

main().catch((err) => {
  console.error(err.stack || err.message);
  process.exitCode = 1;
});
