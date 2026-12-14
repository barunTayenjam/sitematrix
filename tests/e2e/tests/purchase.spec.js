const { test, expect } = require('@playwright/test');

test.describe('purchase flow', () => {
  test('add variation to cart + checkout visible (stop before Place Order)', async ({ page }) => {
    // 1. Add variable product to cart (requires license fields from add-license-keys plugin)
    await page.goto('/product/custom-connector/', { waitUntil: 'load' });
    await page.selectOption('select[name="platform_type"]', 'New');
    await page.fill('input[name="platname-text"]', 'Test Platform');
    await page.fill('input[name="customer_name"]', 'E2E Tester');
    await page.fill('input[name="email"]', `e2e-${Date.now()}@example.test`);
    await page.fill('input[name="contact_number"]', '1234567890');
    await page.fill('input[name="company"]', 'E2E Test Corp');
    await page.selectOption('select[name="attribute_type"]', 'Read');
    await page.click('button.single_add_to_cart_button');
    await page.waitForLoadState('networkidle');
    // 2. Cart page shows item
    await page.goto('/cart/', { waitUntil: 'domcontentloaded' });
    await expect(page.locator('body')).toContainText('Custom Connector');
    // 3. Checkout page renders with billing + payment gateway
    await page.goto('/checkout/', { waitUntil: 'domcontentloaded' });
    await expect(page.locator('#billing_first_name')).toBeVisible();
    await expect(page.locator('input[name="payment_method"]')).toBeVisible();
    // assert Place Order button exists — but do NOT click (would fire SMTP/QuickBooks/Marketo)
    await expect(page.locator('#place_order')).toBeVisible();
    await page.screenshot({ path: 'reports/checkout-page.png', fullPage: true });
  });

  test('license keys endpoint reachable in my-account', async ({ page }) => {
    await page.goto('/my-account/license-keys/', { waitUntil: 'domcontentloaded' });
    const body = await page.locator('body').innerText().catch(() => '');
    expect(body.trim().length).toBeGreaterThan(10);
  });

  test('order-received with real completed order 2749 renders', async ({ page }) => {
    await page.goto('/checkout/order-received/2749/', { waitUntil: 'domcontentloaded' });
    const body = await page.locator('body').innerText().catch(() => '');
    expect(body.trim().length).toBeGreaterThan(10);
  });

  test('invalid order id 999 returns 500 (documented bug)', async ({ page }) => {
    const res = await page.goto('/checkout/order-received/999/', { waitUntil: 'domcontentloaded' });
    expect(res.status()).toBe(500);
  });
});
