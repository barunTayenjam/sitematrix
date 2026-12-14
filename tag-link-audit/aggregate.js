'use strict';

// Aggregate the raw crawl into the triage CSV (house style: actionable- prefix).
// Usage: node aggregate.js [raw-csv]

const fs = require('fs');
const path = require('path');
const csv = require('csv-parser');
const { createObjectCsvWriter } = require('csv-writer');

const rawPath = process.argv[2] || path.join(__dirname, 'tag-links-full.csv');
const outPath = path.join(__dirname, 'actionable-tag-link-sources.csv');
const LOCAL_BASE = (process.env.AUDIT_LOCAL_BASE || 'http://192.168.1.33:8203').replace(/\/$/, '');

// Report only local URLs: rewrite any grazitti.com tag target onto the local host.
function normalizeLocal(url) {
  try {
    const u = new URL(url);
    if (u.hostname === 'grazitti.com' || u.hostname.endsWith('.grazitti.com')) {
      return LOCAL_BASE + u.pathname + u.search;
    }
    return url;
  } catch (_) {
    return url;
  }
}

const rows = [];
fs.createReadStream(rawPath)
  .pipe(csv())
  .on('data', (r) => {
    if (!r.tag_url) return;
    if (r.context.startsWith('excluded:')) return;
    rows.push({
      ...r,
      source_url: normalizeLocal(r.source_url),
      tag_url: normalizeLocal(r.tag_url),
    });
  })
  .on('end', async () => {
    rows.sort((a, b) => a.source_url.localeCompare(b.source_url) || a.tag_url.localeCompare(b.tag_url));
    const writer = createObjectCsvWriter({
      path: outPath,
      header: [
        { id: 'source_url', title: 'source_url' },
        { id: 'tag_url', title: 'tag_url' },
        { id: 'anchor_text', title: 'anchor_text' },
        { id: 'context', title: 'context' },
        { id: 'container_classes', title: 'container_classes' },
      ],
    });
    await writer.writeRecords(rows);
    const bySource = new Map();
    const byContext = {};
    for (const r of rows) {
      if (!bySource.has(r.source_url)) bySource.set(r.source_url, []);
      bySource.get(r.source_url).push(r.tag_url);
      byContext[r.context] = (byContext[r.context] || 0) + 1;
    }
    console.log(JSON.stringify({
      csv: outPath,
      non_excluded_links: rows.length,
      source_pages: bySource.size,
      unique_tag_urls: new Set(rows.map((r) => r.tag_url)).size,
      by_context: byContext,
      sources: [...bySource.entries()].map(([source, tags]) => ({ source, tags })),
    }, null, 2));
  })
  .on('error', (err) => {
    console.error(err.message);
    process.exitCode = 1;
  });
