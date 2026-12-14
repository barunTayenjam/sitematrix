// E2E test helpers for al-2026 site
// Only guards: body text checks for PHP fatal leaks; no console/pageerror collection
// (third-party scripts (Marketo, tawk, GTM) throw noisy errors on LAN mirror without internet).

module.exports = {
  // Check that the rendered body does not contain fatal/PHP-deprecated text.
  // Third-party script failures are ignored (LAN mirror → some resources may 404).
  assertClean: async function (page, label) {
    const body = await page.locator('body').innerText().catch(() => '');
    expect(body, `${label}: PHP fatal/warning leaked`).not.toMatch(
      /Fatal error|Parse error|Warning: Cannot modify header|Deprecated: Optional parameter/
    );
    // body must have meaningful content (not just doctype etc)
    expect(body.trim().length).toBeGreaterThan(10);
  },
};
