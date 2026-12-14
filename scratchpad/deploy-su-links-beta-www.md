# Deploy: /su/ link migration → beta + www

Source of truth: this plan. Local verification done on `wp_su26` (Docker mirror of searchunify.com master, synced 2026-11-25).
Deploy convention: `searchunify.com` repo (branch **`beta`**), manual file copy to server, LiteSpeed purge mandatory, no CI.
Follows `searchunify.com/wp-content/themes/seoinux-child/docs/DEPLOY-CHECKLIST.md`.

## 0. What "this" is (3 change sets)

| # | Change | Local artifact |
|---|--------|----------------|
| A | DB content: 101 rows, 175 distinct `/su/` URL → final URL replacements | fixer module `inc/fix-su-links.php` + cached map `su_fix_su_links_map` (206 entries incl. 4 manual image entries) |
| B | `functions.php`: 11 × connector-logo `src=` swap → `/wp-content/uploads/2026/04/<logo>` (files exist in uploads, byte-identical) | patch script (apply in place, never copy su26's functions.php — it is the wp_glos monolith + fixer require, divergent) |
| C | Elementor post 116821: 4 images (`appinium-lisa-update.png`, `appinium-steve.png`, `appinium_logo.png`, `tiffany.png`) downloaded to `wp-content/uploads/` + map-driven content swap | 4 files + map entries in #A |

Also available but NOT part of this deploy: 110 theme JS/PHP files with `/su/` swaps (bundle/source pairs). Bundles are build output; shipping edited bundles without a rebuild violates the build pipeline. **Decision: skip #110-files for now** — those `/su/` URLs are cookie-policy + asset links inside bundles; they ride the next natural bundle rebuild. If needed sooner, rebuild per-family (`npm run build:<ns>`) after swapping the *sources*, then ship bundle+manifest per the checklist. Flagged at the end of this doc.

## 1. Deploy order

```
beta ──verify──► www
```

Never both at once. Beta first, soak, then promote identical steps to www.

## 2. Per-environment runbook (repeat for beta, then www)

### 2.1 Pre-flight
- [ ] SSH access + WP-CLI on server confirmed (`wp core version`)
- [ ] `wp db export su26-pre-su-links-<env>-<ts>.sql --allow-root` (or mysqldump `--single-transaction --no-tablespaces`) — keep off webroot
- [ ] `wp option get su_fix_su_links_map --format=json` → expect empty/absent on beta+www
- [ ] `wp post get 116821 --field=post_content --allow-root | grep -c 'searchunify.com/su/'` → record baseline (expect 4)
- [ ] `wp post list --post_type=wp_posts... ` — instead run the fixer's own scan in dry-run (next step) — prod may have MORE rows than local (local DB is a snapshot); that is expected and fine: the fixer is content-addressed, not ID-addressed

### 2.2 Deploy the fixer (temporary)
- [ ] Copy `wp-content/themes/seoinux-child/inc/fix-su-links.php` (from local `wp_su26` theme, the tested 653-line version with `include_files => false` callers)
- [ ] Patch ONE require line into prod's own `functions.php` (do NOT overwrite the file):
  ```php
  require_once get_stylesheet_directory() . '/inc/fix-su-links.php';
  ```
  Place before the `su-performance.php` require, matching local layout. Backup functions.php first (`cp functions.php functions.php.bak-su-links-<ts>`).
- [ ] `php -l functions.php` on server

### 2.3 Dry run (review gate)
- [ ] `wp su-links dry-run --allow-root > su26-dry-<env>.json`
- [ ] Review: row count, changed count, skipped list. Expect ≈ local (106/101/26) **plus** any prod-only rows. Investigate any URL that is *new* vs local report before proceeding.
- [ ] No writes yet. Safe to re-run.

### 2.4 Upload 4 images (for #C)
- [ ] `curl -o wp-content/uploads/appinium-lisa-update.png https://www.searchunify.com/su/wp-content/themes/searchunify/assets/img/appinium-lisa-update.png` (same for `appinium-steve.png`, `appinium_logo.png`, `tiffany.png`)
- [ ] `chown www-data:www-data` + verify all 4 return 200 via the site's own domain

### 2.5 Add the 4 image map entries
- [ ] Same `wp eval-file` used locally (script in git? — inline here):
  ```php
  $m = get_option('su_fix_su_links_map', []);
  $new = [
    '/su/wp-content/themes/searchunify/assets/img/appinium-lisa-update.png' => '/wp-content/uploads/appinium-lisa-update.png',
    '/su/wp-content/themes/searchunify/assets/img/appinium-steve.png'       => '/wp-content/uploads/appinium-steve.png',
    '/su/wp-content/themes/searchunify/assets/img/appinium_logo.png'        => '/wp-content/uploads/appinium_logo.png',
    '/su/wp-content/themes/searchunify/assets/img/tiffany.png'              => '/wp-content/uploads/tiffany.png',
  ];
  foreach ($new as $k => $v) { if (($m[$k] ?? null) !== $v) { $m[$k] = $v; } }
  update_option('su_fix_su_links_map', $m, false);
  ```
  (Overwrites the resolver's `null` entries — resolver had marked these unresolved because root twins 404.)

### 2.6 Apply
- [ ] `wp su-links apply --allow-root > su26-apply-<env>.json`
- [ ] Expect `applied: {db: N, files: 0}` (content-only callers), N ≈ 101 local baseline ± prod drift
- [ ] Spot-check 3 rows: `wp post get <id> --field=post_content | grep -c 'searchunify.com/su/'` → 0 for migrated IDs (e.g. 3, 979, 116821)
- [ ] Post 116821: 4 image URLs now `/wp-content/uploads/<name>`, all serve 200 via site domain

### 2.7 functions.php logo swap (change set B)
- [ ] Backup functions.php (done in 2.2)
- [ ] Apply the 11 in-place `str_replace` edits to prod's own functions.php (same eval script as local; the 11 src strings are exact):
  ```
  https://www.searchunify.com/su/wp-content/themes/searchunify/assets/img/{salesforce-logo-connectors.svg, servicenow-logo-connector.svg, slack-logo-coonector.png, khoros-logo-connector.svg, zendesk-logo-connector.svg, sharepoint-logo-connector.png, ms-dynamics-connector.svg, higher-logic-connector.png, madcap-logo-connector.png, appinium-logo-coonector.png, thought-industries-connector.svg}
  → /wp-content/uploads/2026/04/<same-name>
  ```
- [ ] Verify uploads/2026/04 files exist on server (they did locally; confirm 200 via site domain), `php -l`, then `wp eval 'echo do_shortcode("[card_connectors]");'` renders 11 local `src=`

### 2.8 Purge caches (MANDATORY, order matters)
- [ ] LiteSpeed purge all: `wp litespeed-purge all`
- [ ] Verify incognito first load: `X-LiteSpeed-Cache: miss`, second load: `hit`
- [ ] CDN purge for changed URLs if CDN in front
- [ ] Homepage specific purge (`/`)
- [ ] Remember second cache plugin: wp-super-cache may also be active — purge/super-cache flush too

### 2.9 Verify (beta)
- [ ] `curl -s https://beta.../ | grep -c 'searchunify.com/su/'` — home, /privacy-policy/, /sitemap/, 2-3 blog posts, one suva/solutions elementor page → expect 0 or near-0 (only the 8 intentionally-unresolved page URLs may remain in *content*, but pages that don't render those links show 0)
- [ ] Browser: card_connectors grid renders logos (Network tab: local `/wp-content/uploads/2026/04/...` 200, no `/su/` asset requests)
- [ ] Console: no new JS errors

### 2.10 Keep or remove the fixer
- Keep `inc/fix-su-links.php` + require line until the migration has soaked and you're confident no revert is needed. The DB backup lives in option `su_fix_su_links_backup` — reverting requires the module loaded.
- To remove later: delete the require line from functions.php + delete `inc/fix-su-links.php` + purge. The backup option survives in DB; re-add module+require to revert.

### 2.11 Promote to www
- [ ] Repeat 2.1–2.9 on www exactly
- [ ] www extra care: resolver runs ~200 outbound fetches to www itself — run via CLI during low-traffic window; sequential, no burst
- [ ] After www apply: CDN full purge (www CDN scope differs from beta)

## 3. Rollback (per env)
1. DB: `wp su-links revert --allow-root` (needs fixer module still deployed; restores post_content + post_modified from backup option, deletes backup)
2. Or full DB restore: `wp db import su26-pre-su-links-<env>-<ts>.sql` (blunt; loses any edits made after backup)
3. functions.php: restore `.bak-su-links-<ts>` copy
4. Purge LiteSpeed + CDN again after any rollback

## 4. Not shipped (deliberate)
| Item | Why |
|------|-----|
| su26's `functions.php` wholesale | It is the wp_glos monolith + fixer require — divergent from prod; only the require line is patched in, only the 11 src swaps applied |
| `tests/` | Never deployed (repo rule) |
| 110 bundle/source JS files with /su/ swaps | Bundles are generated; shipping edited bundles without rebuild violates build pipeline. Ride the next natural rebuild or do a targeted per-family rebuild later |
| The fixer's admin page long-term | One-time tool; remove require+module after soak period |
| 8 unresolved `/su/` page URLs | 200-live on www, twins 404 — intentionally unchanged |

## 5. Timing
Resolver on www does ~200 sequential HTTP HEAD/GETs against www itself — a few minutes under CLI, no burst. Safe for live; schedule in a low-traffic window anyway (e.g. early morning).
