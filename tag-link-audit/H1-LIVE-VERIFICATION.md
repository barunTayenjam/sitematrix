# Live Multiple-H1 verification (2026-12-01)

Scanned the 783 URLs in `tests/theme/semrush-h1-urls.txt` (the Semrush list the
pasted URLs came from; it is a superset of the pasted list by 3 directory URLs)
against `https://www.grazitti.com`, using the repo's `verify-h1-source.py`
(raw HTML, i.e. what crawlers see). All non-OK results were then re-checked in
Playwright (rendered DOM).

## Result

| Outcome | Count | Notes |
|---|---|---|
| Exactly 1 H1 | 759 | PASS |
| 2 H1 | **13** | FAIL — still multiple H1 on live |
| 0 H1 | 2 | Both are 404 pages (dead URL / directory URL), not an H1 issue |
| curl fetch error | 9 | False positives — Playwright loads all 9 with exactly 1 H1 |
| Playwright errors | 0 | — |

## The 13 URLs still with 2 H1 (confirmed in Playwright DOM)

Each has `<h1 class="blog-detail-heading">Video</h1>` (category strip) plus
`<h1 class="resource_title su_res_title">...title...</h1>`:

1. /resource/crm-videos/grazitti-service-cloud-customization/
2. /resource/data-science/create-your-own-story-using-alteryx/
3. /resource/data-science/leverage-the-contact-washing-machine-to-deliver-sales-ready-leads/
4. /resource/marketing-videos/drupal-powered-innovative-web-development-solutions-by-grazitti/
5. /resource/marketing-videos/grazitti-data-management-services/
6. /resource/marketing-videos/grazitti-interactive-marketing-for-digital-natives/
7. /resource/marketing-videos/hyper-personalization-and-localization/
8. /resource/marketing-videos/improving-conversions-with-landing-pages/
9. /resource/marketing-videos/leveraging-marketo-to-power-customer-post-purchase-journey/
10. /resource/marketing-videos/marketo-one-step-ahead-of-marketing-automation/
11. /resource/marketing-videos/safeguard-marketo-asset-data-with-m-hive/
12. /resource/marketing-videos/seo-movers-and-shakers-2012/
13. /resource/product/contact-washing-machine-a-data-cleansing-app/

Base URL for all: `https://www.grazitti.com`. Visual example:
`h1-shots/crm-videos-grazitti-service-cloud-customization.png` — "Video" banner
heading and the post title both render as H1. No layout breakage observed.

## Expert Insights (the plugin's 2 IDs)

- `/expert-insights/pankaj-sabharwal/` — 1 H1 (`page-title`, the conversation title)
- `/expert-insights/todd-nilson/` — 1 H1 (`page-title`)
- PASS: the banner "Expert Insights" and carousel "Explore More Expert Conversations"
  are no longer H1s.

## Root cause / fix for the remaining 13

This is **theme output, not post content**, so the plugin's DB fix cannot change
it. `tests/theme/H1-FIX-DEPLOY.md` §2 already documents the required change:

> Production still outputs `h1.blog-detail-heading` ("Video") + `h1.resource_title`.
> This repo uses `h2` for the category strip. Deploy
> `wp-content/themes/dp_evolve-Child/single-resource.php` to production.

Deploy that template change (it converts `h1.blog-detail-heading` to `h2`), purge
cache, then re-run the sweep; expect 1 H1 on all 13.

## Visual regression test of the proposed fix (local + live)

Simulated the fix in-browser (replace `h1.blog-detail-heading` with
`h2.blog-detail-heading`, same class/content) and compared screenshots with
ImageMagick `compare -metric AE` at 1440×900:

| Scenario | H1 count | Heading font | Box | Pixel diff vs original |
|---|---|---|---|---|
| Local original | 2 | 46px | 128,131,1170,90 | — |
| Local bare `h1`→`h2` | 1 | **38px** | 128,131,1170,80 | **95,488 px (7.4%) — REGRESSION** |
| Local `h2` + `font-size:46px` | 1 | 46px | 128,131,1170,90 | 25 px (0.002%) — antialiasing only |
| Live original | 2 | 46px | 128,131,1170,90 | — |
| Live `h2` + `font-size:46px` | 1 | 46px | 128,131,1170,90 | **0 px — pixel-perfect** |

**Conclusion:** a bare tag swap is NOT safe — the "Video" heading shrinks from
46px to 38px. The change must ship with a CSS rule preserving the size, e.g.
`h2.blog-detail-heading { font-size: 46px; }` (or an explicit font-size on
`.blog-detail-heading`). With that rule, no visual regression on either instance
and H1 count becomes 1.

Note: local and live are not pixel-identical overall (122,467 px differ) because
their content/assets differ, but the category heading's computed styles and box
match exactly on both, so the local comparison is a valid style proxy; the live
simulation is the authoritative no-regression proof.

No source files were modified — this was an in-browser simulation only.
Screenshots: `h1-regression/` (local-before, local-simulated-h2,
local-simulated-h2-with-css, live-before, live-simulated-h2-with-css).

## Preprod check (13 planned resource pages only)

`https://preprod.grazitti.com` — Playwright DOM, same 13 URLs:

- **All 13 have exactly 1 H1** (`resource_title`), and the "Video" category strip
  is now `<h2 class="blog-detail-heading">`. So the H1 issue **is fixed on preprod**.
- Visual comparison against live (1440×900 viewport, ImageMagick AE):

| Page | Pixel diff live vs preprod |
|---|---|
| crm-videos/grazitti-service-cloud-customization | 36.5% |
| data-science/create-your-own-story-using-alteryx | 18.2% |
| data-science/leverage-the-contact-washing-machine… | 12.0% |
| 9 × marketing-videos pages | 6.5% – 7.4% |
| product/contact-washing-machine… | 8.1% |

Differences are **not only the H1 fix**:
1. The "Video" heading is 46px on live (H1) but **38px on preprod (H2)** — this
   is exactly the bare-tag-swap regression measured above. Preprod needs the
   `font-size:46px` rule to match live.
2. Preprod renders a YouTube embed iframe at `[313,305,800,400]` on these
   resource pages; live has **no** YouTube iframe (only a zero-size
   Marketo XDFrame). That is instance/content drift, unrelated to the H1 fix,
   and accounts for most of the large pixel differences.
3. Page title font is 28px on both — no difference there.

Conclusion: preprod demonstrates the H1 fix works (1 H1), but it is **not
visually identical to live**; ship the `h2.blog-detail-heading{font-size:46px}`
CSS along with the template change, and investigate the video-embed drift
separately.

Screenshots: `tag-link-audit/preprod-h1/` (13), compared against
`tag-link-audit/h1-shots/`.

## Local fix applied (2026-12-01)

File: `wp_gz/wp-content/themes/dp_evolve-Child/single-resource.php` (lines 34–35).
Note: `wp_*/` is gitignored, so this is a local-disk change only, not a git diff.

```php
<style>h2.blog-detail-heading{font-size:46px}</style>
<h2 class="blog-detail-heading"><a href="/resources?cat=<?php echo "videos"; ?>">Video</a></h2>
```

The `!important` is not needed — a plain `h2.blog-detail-heading{font-size:46px}`
wins over the UA h2 default and leaves the `su_res_category` h2 (36px) untouched.

Verification after the change:

- `php -l` clean.
- All 13 pages on local: **1 H1** each, "Video" strip is H2 at **46px**, no overflow.
- Screenshot of the fixed page vs the original: **25 differing pixels (0.002%)** —
  antialiasing only, i.e. visually identical (`h1-regression/local-fixed.png`).

Deploy plan for preprod and live (2 files/actions):
1. Deploy `single-resource.php` with the h1→h2 change **and** the inline CSS rule
   together — splitting them causes the 38px regression seen on preprod.
2. Purge page/CDN cache, then re-run the 13-URL sweep expecting 1 H1 and a 46px
   "Video" heading on both instances.

## Cherry-pick to `~/Documents/Code/grazitti` (preprod repo)

The target repo already had the `h1`→`h2` change; only the inline CSS was
missing. Added the one-line rule to its
`wp-content/themes/dp_evolve-Child/single-resource.php`, `php -l` clean, and
committed on branch `preprod` as `0a7eda200` (not pushed):

```
fix(theme): keep Video heading at 46px after H1 to H2 demotion
```

Browser simulation on preprod confirms the rule: heading 38px → 46px, box
`[128,131,1170,90]` (matches live), H1 count stays 1. The large pixel diff vs
the pre-fix preprod screenshot is the expected 10px downward content shift from
restoring the 46px heading.

## Final live vs preprod heading comparison

Preprod now serves the cherry-picked inline rule (confirmed in its HTML source),
so no simulation was needed for the final check. Same page on both instances:

| | Live | Preprod |
|---|---|---|
| Video heading tag | H1 | H2 |
| Font | 46px | 46px |
| Weight / color | 400 / white | 400 / white |
| Background | transparent | transparent |
| Padding / margin | 3px 0 25px / 0 | 3px 0 25px / 0 |
| Text shadow | 2px 2px 2px black | 2px 2px 2px black |
| Box | 128,131,1170,90 | 128,131,1170,90 |
| H1 count on page | 2 (issue) | 1 (fixed) |

Element-level screenshot of the heading: **0 differing pixels** between live and
preprod (`h1-regression/heading-live.png` vs `heading-preprod-current.png`).
All 13 planned pages on preprod: 1 H1 each, H2 "Video" at 46px, box height 90.
Only structural difference is H1 vs H2, which is the intended fix.

## Final live verification (after deploy)

Playwright on all 13 live URLs:

- HTTP 200 on all 13; **1 H1** each; "Video" strip is H2 at **46px**, box height 90.
- No PHP errors/warnings (`Parse error|Fatal error|Warning:|Notice:|Deprecated:`)
  in the first 20k chars of any page; no horizontal overflow; titles present.
- Live HTML source contains both `<h2 class="blog-detail-heading">…Video…</h2>`
  and the inline rule `h2.blog-detail-heading{font-size:46px}` — fix is deployed.
- **Visual drift: zero.** Every post-fix screenshot is pixel-identical to the
  pre-fix live screenshot (`compare -metric AE` = 0 on all 13;
  `live-final/` vs `h1-shots/`).
- Console errors are unchanged/pre-existing: blocked Facebook pixel,
  `W is not defined` in theme `jquery-ui.js`, `ga is not defined`. None are new.

Live vs preprod still differs (6.5–36.5%) for reasons unrelated to this fix —
preprod renders YouTube embeds that live does not. The heading element itself is
pixel-identical between instances (0 px).

## Artifacts

- `tests/theme/reports/h1-source-verify-20261201-100000.json` / `.csv`
- `tag-link-audit/live-final/` — 13 post-fix live screenshots
- `tag-link-audit/h1-shots/` — 15 Playwright screenshots (13 failures + 2 expert pages)
- `tag-link-audit/h1-regression/` — before/after regression screenshots
