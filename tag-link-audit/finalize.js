'use strict';

// Build the authoritative report from the exhaustive HTTP crawl and compare it
// against the WP-CLI content scan. Writes actionable-tag-link-sources.csv.

const fs = require('fs');
const path = require('path');
const csv = require('csv-parser');
const { createObjectCsvWriter } = require('csv-writer');

const DIR = __dirname;
const readCsv = (file) => new Promise((resolve, reject) => {
  const rows = [];
  if (!fs.existsSync(file)) return resolve(rows);
  fs.createReadStream(file).pipe(csv())
    .on('data', (r) => rows.push(r))
    .on('end', () => resolve(rows))
    .on('error', reject);
});

(async () => {
  const httpRows = await readCsv(path.join(DIR, 'tag-links-http.csv'));
  const cliRows = await readCsv(path.join(DIR, 'tag-links-fast.csv'));

  const included = httpRows.filter((r) => r.tag_url && !r.context.startsWith('excluded:'));
  const seen = new Set();
  const unique = included.filter((r) => {
    const key = `${r.source_url}|${r.tag_url}`;
    if (seen.has(key)) return false;
    seen.add(key);
    return true;
  });
  unique.sort((a, b) => a.source_url.localeCompare(b.source_url) || a.tag_url.localeCompare(b.tag_url));

  const out = path.join(DIR, 'actionable-tag-link-sources.csv');
  await createObjectCsvWriter({
    path: out,
    header: [
      { id: 'source_url', title: 'source_url' },
      { id: 'tag_url', title: 'tag_url' },
      { id: 'anchor_text', title: 'anchor_text' },
      { id: 'context', title: 'context' },
      { id: 'container_classes', title: 'container_classes' },
    ],
  }).writeRecords(unique);

  const key = (r) => `${r.source_url}|${r.tag_url}`;
  const cliSet = new Set(cliRows.filter((r) => r.tag_url).map(key));
  const httpSet = new Set(unique.map(key));
  const missingFromCli = [...httpSet].filter((k) => !cliSet.has(k));
  const extraInCli = [...cliSet].filter((k) => !httpSet.has(k));
  const byContext = {};
  for (const r of httpRows) byContext[r.context] = (byContext[r.context] || 0) + 1;

  console.log(JSON.stringify({
    csv: out,
    http_rows_total: httpRows.length,
    excluded_blog_faq_links: httpRows.length - included.length,
    non_excluded_links: unique.length,
    source_pages: new Set(unique.map((r) => r.source_url)).size,
    unique_tag_urls: new Set(unique.map((r) => r.tag_url)).size,
    by_context: byContext,
    http_vs_cli: { missing_from_cli_scan: missingFromCli, extra_in_cli_scan: extraInCli },
  }, null, 2));
})().catch((e) => { console.error(e.message); process.exitCode = 1; });
