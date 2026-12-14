# FAQ H5 -> H3: theme CSS changes (plugin 1.6.6)

Why: converting `<h5>` to `<h3>` dropped the theme's h5 styling (a bare h3 gets the global `h3 { 24px / 400 }` rule, and page-level `custom_css` is written against `h5`). Converted headings now carry the class `gz-faq-h3`; the two theme edits below give that class the exact former h5 look. Nothing else on the site is affected: no element has `gz-faq-h3` until the plugin converts it.

Deploy these as **patches, not whole-file overwrites** (the theme dir is under a gitignored `wp_*/` path, so there is no git history; whole-file upload could overwrite other changes on preprod/live). Order: theme edits -> purge caches -> plugin zip -> apply IDs.

Files (under `wp-content/themes/dp_evolve-Child/`):
1. `inc/gz-faq-css-compat.php` - one added block in the selector-mirroring loop (all h5 selectors in ACF `custom_css` are also mirrored onto `h3.gz-faq-h3`). Must already be `require_once`d from `functions.php` (line ~5937 locally).
2. `new-template/css/style-inner.css` - two additions (base rule after the `#faq-tab-content .card > h3.mb-0` block; mobile `.salesforce-prediction` mirror).

## Exact diffs (local vs previous)

### inc/gz-faq-css-compat.php
```diff
@@ -10,6 +10,9 @@
  * page CSS keeps working without editing ~100 pages in the database. Selectors that already have
  * an h3 twin, and non-FAQ h5 selectors (card titles, plain content h5), are left alone.
  * A bare `.card h5` rule is mirrored as `.card .card-header h3.mb-0` (accordion header only).
+ *
+ * Headings converted by the Semrush FAQ fix plugin carry the marker class `gz-faq-h3`; every h5
+ * selector is also mirrored onto `h3.gz-faq-h3` so they keep the exact h5 look.
  */
 
 if ( ! function_exists( 'gz_faq_mirror_h5_selectors_to_h3' ) ) {
@@ -45,6 +48,10 @@
 					if ( ! preg_match( $h5, $part ) ) {
 						continue;
 					}
+					// Headings converted by the Semrush FAQ fix carry .gz-faq-h3 and keep whatever classes the
+					// h5 had (e.g. h5.card-header -> h3.card-header), so mirror every h5 selector onto them.
+					$marker = '/(?<![\w.#-])h5(?![\w-])/i';
+					$twins[] = preg_replace( $marker, 'h3.gz-faq-h3', $part, 1 );
 					// Never card titles / images / bodies: those are real h5 content headings.
 					if ( preg_match( '/card-(title|img|body|text|footer)/i', $part ) ) {
 						continue;
```

### new-template/css/style-inner.css
```diff
@@ -13751,6 +13751,16 @@
   color: #333;
 }
 
+/* Headings converted h5 -> h3 by the Semrush "FAQ headings (H3)" plugin fix carry .gz-faq-h3 and
+   keep the exact former h5 look (bootstrap h5: 1.25rem / 500; line-height normal). Page-level
+   h5 rules are mirrored onto h3.gz-faq-h3 by inc/gz-faq-css-compat.php. Keep this after the
+   global h3 rule so it wins on equal specificity. */
+h3.gz-faq-h3 {
+  font-size: 1.25rem;
+  font-weight: 500;
+  line-height: normal;
+}
+
 .gz-form-modal .modal-header {
   position: relative;
   justify-content: center;
@@ -22345,7 +22355,8 @@
     padding-right: 20px;
   }
 
-  .salesforce-prediction h5 {
+  .salesforce-prediction h5,
+  .salesforce-prediction h3.gz-faq-h3 {
     font-size: 19px;
   }
 
```

## Verification done locally
- All 26,458 stored `custom_css` values: filter output differs from the old filter only by added `gz-faq-h3` selectors (16,104 values gain twins); no balanced value became unbalanced (2,870 were already unbalanced in the DB).
- 9 target pages x 2 widths (1440/390): 0 computed-style/layout differences vs pre-apply baseline.
- 240-page HTML diff old vs new theme files (180 returned 200): only added `gz-faq-h3` selectors; 60 URLs 404 locally under both.
- Plugin apply/audit/revert/re-apply tested on the local `gz` site.

## Known limits
- 8 icon-card `h5.card-header` titles on post 88946 (carousel-slider ACF `short_description`, 18 posts total) stay h5; the plugin only edits `post_content`.
- Preprod/live state of `gz-faq-css-compat.php` and `style-inner.css` not verified.
- Rollback: plugin Rollback restores post content from backup meta; theme edits are additive (remove the two blocks to undo).

## Addendum: preprod variant (grazitti repo, branch `preprod`)

Preprod's `style-inner.css` differs from the local clone: the FAQ accordion rule is `#faq-tab-content .card-header>h3.mb-0 { ... line-height: 1.2 ... }` (higher specificity, no `:where()`), so it overrides the base rule on converted headings. The patch applied there therefore also carries two id-scoped overrides (also added to the local file):

```css
#faq-tab-content .card-header>h3.mb-0.gz-faq-h3 { line-height: normal; }
/* inside the existing mobile @media block that styles .salesforce-prediction h5: */
.salesforce-prediction h3.gz-faq-h3,
#faq-tab-content.salesforce-prediction .card-header>h3.mb-0.gz-faq-h3 { font-size: 19px; }
```

Note `#faq-tab-content` and `.salesforce-prediction` are the same element on these pages (`section#faq-tab-content.salesforce-prediction`), so the selector has no space between them.

Verified with the preprod-patched file on the local site: 164 headings (9 pages x 2 widths), 0 style/layout diffs vs pre-apply baseline.
