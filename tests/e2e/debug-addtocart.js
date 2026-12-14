const { chromium } = require('@playwright/test');

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ ignoreHTTPSErrors: true });
  const msgs = [];
  page.on('console', m => msgs.push(`${m.type()}: ${m.text()}`));
  page.on('pageerror', e => msgs.push('PAGEERR: ' + e.message));
  await page.goto('https://192.168.31.207:9213/product/custom-connector/', { waitUntil: 'load' });

  await page.selectOption('select[name="platform_type"]', 'New');
  await page.fill('input[name="platname-text"]', 'Test Platform');
  await page.fill('input[name="customer_name"]', 'E2E Tester');
  await page.fill('input[name="email"]', `e2e-${Date.now()}@example.test`);
  await page.fill('input[name="contact_number"]', '1234567890');
  await page.fill('input[name="company"]', 'E2E Test Corp');
  await page.selectOption('select[name="attribute_type"]', 'Read');
  await page.waitForTimeout(1200);

  console.log('variation_id =', await page.locator('input[name="variation_id"]').inputValue());
  console.log('product_id   =', await page.locator('input[name="product_id"]').inputValue());
  const btn = page.locator('.single_add_to_cart_button');
  console.log('button disabled:', await btn.isDisabled());

  await btn.click();
  await page.waitForTimeout(3000);
  console.log('URL after click:', page.url());
  console.log('console:', msgs.join('\n') || 'none');
  await browser.close();
})();
