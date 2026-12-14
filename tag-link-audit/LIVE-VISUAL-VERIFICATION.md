# Live visual verification — "Formatted as Page link"

Checked 2026-12-01 against `https://www.grazitti.com`, all 123 IDs from
`deploy/live-ids.json`. The fix removes `<a href="/wp-content/uploads/...">`
wrappers around inline images (Gutenberg `linkDestination: none`).

## Verdict

**Source content is fixed; live delivery is not consistently fixed.** A fixed
variant exists for every ID, but stale cached HTML is still served on a
significant share of requests. From a visitor's perspective the issue is
**intermittently still present**.

## Issue status (HTTP, 3 samples per URL)

| Class | Count | IDs |
|---|---|---|
| CLEAN (0/3 stale) | 89 | — |
| INTERMITTENT (1–2/3 stale) | 28 | 713, 748, 770, 790, 850, 2638, 2678, 3078, 3167, 3769, 4525, 30723, 31522, 31542, 31569, 32181, 32307, 32342, 33801, 34004, 36431, 36531, 36748, 38049, 38358, 47895, 48174, 54960 |
| STALE_ALL (3/3 stale) | 6 | 2670, 2722, 30696, 31758, 32309, 54971 |

Stale and fresh responses have different byte lengths for the same URL (e.g.
713: 305,764 vs 305,548 bytes), confirming two cached copies rather than a
partial database apply. Cache-busting query strings did not reliably bypass it.

## Browser verification (Playwright, 1440×900)

All 123 pages loaded; each was screenshotted and measured.

- Stale variant rendered on 8 pages: **2678, 3078, 31542, 32307, 32342,
  36531, 47895, 54960** (image wrapped in `<a>` to the media file,
  `cursor: pointer`).
- Reloading the same URL flips between variants — e.g. 54960 showed
  `wrapped: true / cursor: pointer` on tries 1–6 and `wrapped: false /
  cursor: auto` on tries 7–8. This confirms the fixed markup is live at source
  and the problem is cache propagation.
- No layout regressions found: 123/123 pages have content, no broken images
  (`naturalWidth === 0`), no zero-size images in the article area except lazy
  images below the fold on 31542/32423, and no horizontal overflow.
- Short pages (2521, 54960, 54971) are legitimately short infographic/article
  pages, not truncated content. 32423 is a product page with a different,
  intentional layout.
- Console errors are pre-existing site issues (blocked Facebook pixel,
  `W is not defined` in theme `jquery-ui.js`, `ga is not defined`), unrelated
  to this fix.

## Recommendation

Purge **all** cache layers for the 34 affected URLs — page cache, object cache,
and every CDN/origin cache node — then re-run `live-verify-multi.py`. Verify that
all nodes return identical HTML. The plugin's own per-post purge evidently did
not clear every cached copy.

## Re-run on the 34 not-clean IDs (same day)

| Source | Still showing stale variant | Clean on all re-samples |
|---|---|---|
| HTTP, 3 samples/URL | 26 (22 intermittent, 4 stale-all: 770, 30696, 31569, 48174) | 8 (850, 2670, 2722, 4525, 31758, 36531, 47895, 54960) |
| Browser, 2 loads/URL | 25 | 9 (790, 2638, 2670, 2678, 3167, 30723, 32307, 32309, 38049) |

26 IDs where the stale variant appeared in both HTTP and browser re-runs:
**713, 748, 770, 850, 2722, 3078, 31522, 31542, 31569, 31758, 32181, 32342,
33801, 34004, 36431, 36531, 36748, 38358, 47895, 48174, 54960, 54971** (plus
2638, 2678, 3769, 30723 seen stale in HTTP only).

Some IDs flipped class in both directions (6 stale-all → clean, 3 intermittent →
stale-all), confirming random cache-node selection rather than a progressing
purge. No broken images or layout overflow on any re-run sample.

## Cache-buster test and "are they actually fixed?" (final)

Cache-busting was tested with: `?_cb=<random>` on canonical URLs (query string
survives WP's canonical redirect), `Cache-Control: no-cache` + `Pragma` +
`If-Modified-Since`, and unique User-Agents. **None reliably bypasses it** —
e.g. 30696 stayed stale in 3/3 `?_cb` fetches and 54960 in 2/3. Response headers
show `cf-cache-status: DYNAMIC` (Cloudflare is not caching) and origin
`cache-control: no-store`. The mixed variants therefore come from an
**origin-side page cache with multiple cache copies**, not the CDN.

To rule out "they were never actually fixed", the live stale/fixed HTML byte
differences were compared with the byte reduction produced by the plugin's own
`transform_content()` on the identical local DB copy (the local DB is a pre-fix
snapshot; all 34 IDs there still have the links and no applied/backup meta).
**30/30 match exactly** — e.g. 713: 305,764−305,548 = 216 = 4,853−4,637;
54960: 139,761−139,672 = 89 = 783−694; 36748: 989 = 989. The fixed HTML is
byte-for-byte the plugin transform output, so the apply did happen and the
residual links come only from a pre-apply cached copy. The transform itself
removes all bad links on all 34 IDs when tested directly.

### Real-time-key cache buster (`?<milliseconds>=<unique string>`)

Requested follow-up: use the real current time as the query **key** on the real
permalink. Tested on 713, 30696, 54960, 54971, 31542, 36748, 850 — key kept in
the final URL, but the stale variant still appeared intermittently (e.g. 713:
bad=2,0,2,0; 36748: bad=12,0,12,12; 850: bad=9,0,0,0). Unix-second keys and
unique-string values behaved the same. So **no query-string cache buster works**
— the origin cache key ignores it entirely.

### Artifacts for this section

- `cachebuster-test.py`, `realtime-buster-test.py`,
  `realtime-key-buster-test.py`, `time-buster-test.py`,
  `proof-transform.py`, `proof-transform.json`
- Local DB checks were run via `./matrix wp gz eval-file` (temp scripts removed)

## Artifacts

- `live-verify-recheck.py`, `live-verify-recheck.json/csv` — targeted re-run
- `recheck-shots/<id>.png` — 25 screenshots of stale-variant renders
- `live-verify.py`, `live-verify-multi.py`, `live-diagnose.py` — audit scripts
- `live-verify.json/csv`, `live-verify-multi.json/csv` — per-ID results
- `verify-shots/<id>.png` — 123 viewport screenshots
- `contact-1.png` … `contact-5.png` — visual contact sheets in ID order
