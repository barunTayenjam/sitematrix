# Live deployment — Semrush Audit and Fixes 1.6.2

Package: `grazitti-semrush-audit-fixes-1.6.6.zip` (62 KB). Paste-ready ID arrays are also shown on the **local** plugin page under **IDs for live**, one copy-ready array per fix heading. `live-ids.json` is a backup copy of those arrays.

## 0. Deploy theme CSS first (required for the FAQ headings fix)

Upload these two files from `dp_evolve-Child` to live and purge caches **before** applying `faq-h3`, otherwise converted headings lose their h5 styling:

- `inc/gz-faq-css-compat.php` (mirrors page `custom_css` h5 selectors onto `h3.gz-faq-h3`; must be required from `functions.php`)
- `new-template/css/style-inner.css` (h5 base for `h3.gz-faq-h3`)

## 1. Upload plugin code

Upload/unzip the package to `wp-content/plugins/grazitti-semrush-audit-fixes/` on live, replacing the existing plugin folder. **Check Plugins → Installed Plugins and activate "Semrush Audit and Fixes" if it is not active** (the live DB we imported did not have it active). Activation only registers the fix tasks; it does not change content.

## 2. Confirm live mode

Open `wp-admin/tools.php?page=grazitti-semrush-audit-fixes`.

Because the live host is not `192.168.*.*`, **live mode turns on automatically**. The page should show a single card, **Apply to specific posts**, and no fix tabs. If tabs appear, live mode is off — set it by visiting the page once and ticking nothing (auto-detect) or re-uploading the correct plugin version.

Server-side confirmation: full-site Scan returns `403 {"code":"live_mode"}`.

## 3. IDs from the local scan (generated 2026-12-01 from local `gz`)

**Formatted as Page link — 123 IDs**

```
416,431,623,661,690,713,748,770,790,850,1054,1274,1363,1490,1533,1546,1657,1666,1712,1771,1804,1815,1829,1862,1892,1957,1971,1988,2009,2021,2095,2116,2159,2169,2184,2254,2265,2297,2429,2441,2459,2521,2526,2536,2625,2638,2670,2678,2722,3078,3167,3769,4525,30696,30723,30778,30840,30870,30898,30957,30958,30980,31124,31141,31152,31166,31310,31429,31459,31493,31522,31542,31569,31758,31778,31839,31860,31889,31915,32046,32085,32113,32151,32158,32174,32181,32307,32309,32342,32423,32467,32486,32524,33795,33799,33800,33801,33802,33803,33804,33805,33812,33813,33814,33815,34004,36111,36431,36531,36748,36890,36982,37344,37420,37884,38049,38062,38358,47895,48174,48245,54960,54971
```

**Multiple H1 tags — 2 IDs**

```
156925,158235
```

**FAQ headings (H3) — 9 IDs**

```
63412,79490,81669,85162,86262,88007,88946,90830,126206
```

These are the IDs from the local database copy. IDs are identical across local and live (confirmed).

## 4. Run per task

For each task in order:

1. On the **local** page, open **IDs for live** and use **Copy** for that fix heading. (The arrays are a superset: currently affected IDs plus posts with backups, so an ID fixed during local testing is still offered to live.)
2. On **live**, choose the same fix from the dropdown and paste the copied array.
3. Click **Preview** — writes nothing. Confirm the count matches the number above.
4. Click **Apply** and keep the tab open until the progress bar reaches 100%.
5. Spot-check 2–3 posts in wp-admin.

Do all three tasks before checking cached front-end pages; the plugin purges WP Rocket / W3TC for each post it changes, but if live uses another cache layer, purge it manually.

## 5. Rollback

Open **Rollback** in the same card and use the per-fix button. Each applied post was backed up to post meta before writing, so revert restores the original content exactly.

## 6. Verification after apply

For a few IDs, confirm the applied marker exists in post meta (e.g. `_grazitti_semrush_fix_image_resource_links_applied`) and the content no longer has the issue. The E2E on local verified exact before/after hashes and successful revert.
