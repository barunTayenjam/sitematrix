const { test, expect } = require('@playwright/test');

const products = [
  'sap-s-4-hana-cloud', 'custom-connector', 'bazaarvoice',
  'azure-analysis-services', 'ssas-tabular', 'adp-automatic-data-processing',
  'sql-server-analysis-services', 'linkedin-ads', 'youtube-analytics',
  'smartsheet', 'google-cloud-storage', 'asana', 'survey-monkey',
  'basecamp', 'microsoft-dynamics-crm', 'yelp', 'yext',
  'doubleclick-dcm', 'youtube', 'lithium', 'google-tag-manager',
];

test.describe('product pages', () => {
  for (const slug of products) {
    test(`${slug} renders product page`, async ({ page }) => {
      await page.goto(`/product/${slug}/`, { waitUntil: 'domcontentloaded' });
      await expect(page).toHaveTitle(/\S/);
      await expect(page.locator('h1, h2').first()).toBeVisible();
    });
  }
});

test('variable product has variation selector', async ({ page }) => {
  await page.goto('/product/custom-connector/', { waitUntil: 'domcontentloaded' });
  await expect(page.locator('select[name="attribute_type"]')).toBeVisible();
  await page.selectOption('select[name="attribute_type"]', { label: 'Read' });
});

test('custom connector add-to-cart form validates required fields', async ({ page }) => {
  await page.goto('/product/custom-connector/', { waitUntil: 'domcontentloaded' });
  // empty submit should fail HTML5 validation → stay on product page
  await page.click('button.single_add_to_cart_button');
  await page.waitForTimeout(1000);
  await expect(page).toHaveURL(/\/product\/custom-connector\//);
});
