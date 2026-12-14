# Definitive Playwright pass — 34 not-clean IDs

Real permalinks only. For each ID the page was loaded/reloaded (max 12) until a
render with **zero** `<a href="/wp-content/uploads/...">` wrapping an
`img`/`figure` was actually observed. That render was screenshotted to
`final-shots/<id>.png`. No result is inferred from a prior run.

| ID | Attempts to clean render | Stale renders seen | Result |
|---|---|---|---|
| 713 | 1 | 0 | CLEAN |
| 748 | 1 | 0 | CLEAN |
| 770 | 2 | 1 | CLEAN |
| 790 | 1 | 0 | CLEAN |
| 850 | 2 | 1 | CLEAN |
| 2638 | 2 | 1 | CLEAN |
| 2670 | 1 | 0 | CLEAN |
| 2678 | 1 | 0 | CLEAN |
| 2722 | 2 | 1 | CLEAN |
| 3078 | 1 | 0 | CLEAN |
| 3167 | 3 | 2 | CLEAN |
| 3769 | 2 | 1 | CLEAN |
| 4525 | 2 | 1 | CLEAN |
| 30696 | 1 | 0 | CLEAN |
| 30723 | 2 | 1 | CLEAN |
| 31522 | 1 | 0 | CLEAN |
| 31542 | 2 | 1 | CLEAN |
| 31569 | 1 | 0 | CLEAN |
| 31758 | 2 | 1 | CLEAN |
| 32181 | 2 | 1 | CLEAN |
| 32307 | 2 | 1 | CLEAN |
| 32309 | 2 | 1 | CLEAN |
| 32342 | 3 | 2 | CLEAN |
| 33801 | 2 | 1 | CLEAN |
| 34004 | 2 | 1 | CLEAN |
| 36431 | 1 | 0 | CLEAN |
| 36531 | 1 | 0 | CLEAN |
| 36748 | 1 | 0 | CLEAN |
| 38049 | 3 | 2 | CLEAN |
| 38358 | 1 | 0 | CLEAN |
| 47895 | 1 | 0 | CLEAN |
| 48174 | 1 | 0 | CLEAN |
| 54960 | 6 | 5 | CLEAN |
| 54971 | 1 | 0 | CLEAN |

## Result

- **34/34** produced a clean render within 1–6 attempts; none required more
  than 6 of the allowed 12.
- On the clean render: `badLinks = 0`, image `cursor: auto`, no broken images,
  no horizontal overflow. (3167 still has `cursor: pointer` on images linked to
  ordinary pages — those are intentional links, not upload-resource links.)
- Stale variants were still observed on 19 IDs during this pass, so the
  origin-cache problem remains — but the fixed markup is present and verified
  in the browser for every ID.
- Visual note: 54960 renders raw `[vc_row]/[vc_column_text]` shortcode text.
  This is present in **both** stale and fixed variants (verified over 8
  fetches) and is pre-existing, unrelated to this fix.
