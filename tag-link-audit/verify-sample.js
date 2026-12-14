'use strict';

// Cross-check: render N random local pages over HTTP and compare non-FAQ tag links
// against the CSV produced by the WP-CLI content scan.
const fs = require('fs');
const path = require('path');
const axios = require('axios');
const cheerio = require('cheerio');
const pLimit = require('p-limit');
const csv = require('csv-parser');

const BASE = process.env.AUDIT_ORIGIN || 'http://192.168.31.207:8203';
const N = parseInt(process.argv[2], 10) || 40;
const csvPath = path.join(__dirname, 'actionable-tag-link-sources.csv');

function normalize(href) {
  try {
    const u = new URL(href, BASE);
    if (u.hostname === 'grazitti.com' || u.hostname.endsWith('.grazitti.com')) {
      return new URL(u.pathname + u.search, BASE).href;
    }
    return u.href;
  } catch (_) {
    return href;
  }
}

(async () => {
  const sm = (await axios.get(`${BASE}/post-sitemap.xml`, { timeout: 15000 })).data;
  const $$ = cheerio.load(sm, { xmlMode: true });
  const all = [];
  $$('url > loc').each((_, el) => {
    const raw = $$(el).text().replace(/^<!\[CDATA\[|\]\]>$/g, '').trim();
    if (raw.startsWith(BASE)) all.push(raw);
  });
  const picked = all.sort(() => Math.random() - 0.5).slice(0, N);

  const known = new Set();
  await new Promise((resolve, reject) => {
    fs.createReadStream(csvPath).pipe(csv())
      .on('data', (r) => known.add(`${r.source_url}|${r.tag_url}`))
      .on('end', resolve).on('error', reject);
  });

  const limit = pLimit(4);
  const extra = [];
  let checked = 0;
  await Promise.all(picked.map((url) => limit(async () => {
    try {
      const html = (await axios.get(url, { timeout: 20000 })).data;
      const $ = cheerio.load(html);
      $('a[href]').each((_, el) => {
        const href = $(el).attr('href') || '';
        let pathname;
        try { pathname = new URL(href, url).pathname; } catch (_) { return; }
        if (!/\/tag\/[^/]+\/?$/.test(pathname)) return;
        let n = el, excluded = false;
        for (let i = 0; i < 6 && n && n.type === 'tag'; i++) {
          const cls = $(n).attr('class');
          if (cls && cls.includes('nt-blog-tags')) excluded = true;
          n = n.parent;
        }
        if (excluded) return;
        const pair = `${url}|${normalize(href)}`;
        if (!known.has(pair)) extra.push({ source: url, tag: normalize(href), text: $(el).text().trim().slice(0, 60) });
      });
      checked++;
    } catch (e) {
      console.error(`FAIL ${url}: ${e.response?.status || e.message}`);
    }
  })));

  console.log(JSON.stringify({ sampled: picked.length, rendered_ok: checked, unexpected_non_faq_links: extra }, null, 2));
})().catch((e) => { console.error(e.message); process.exitCode = 1; });
