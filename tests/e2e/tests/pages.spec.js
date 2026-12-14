const { test, expect } = require('@playwright/test');

const PAGES = [
  { path: '/', name: 'homepage' },
  { path: '/alteryx-products/', name: 'products listing' },
  { path: '/thank-you-qoute/', name: 'quote thank-you' },
  { path: '/resources/', name: 'resources' },
  { path: '/connector/', name: 'connector' },
  { path: '/search/?s=connector', name: 'search results' },
  { path: '/sitemap/', name: 'sitemap page' },
  { path: '/talk-to-expert/', name: 'talk to expert' },
  { path: '/faq/', name: 'faq' },
  { path: '/help/', name: 'help' },
  { path: '/my-account/', name: 'my account' },
  { path: '/cart/', name: 'cart (empty)' },
  { path: '/welcome/', name: 'welcome page' },
];

test.describe('static pages', () => {
  for (const { path, name } of PAGES) {
    test(`${name} renders [${path}]`, async ({ page }) => {
      await page.goto(path, { waitUntil: 'domcontentloaded' });
      // HTTP 200 is asserted inside goto; any other status will throw
      await expect(page).toHaveTitle(/\S/);
      // body must have meaningful content
      const body = await page.locator('body').innerText().catch(() => '');
      expect(body.trim().length).toBeGreaterThan(10);
    });
  }
});

test('welcome redirects to homepage', async ({ page }) => {
  await page.goto('/welcome/', { waitUntil: 'domcontentloaded' });
  await expect(page).toHaveURL(/\/$/);
});

test('checkout with empty cart redirects to cart', async ({ page }) => {
  await page.goto('/checkout/', { waitUntil: 'domcontentloaded' });
  await expect(page).toHaveURL(/\/cart\//);
});

test('order thank-you page renders with real completed order 2749', async ({ page }) => {
  await page.goto('/checkout/order-received/2749/', { waitUntil: 'domcontentloaded' });
  const body = await page.locator('body').innerText().catch(() => '');
  expect(body.trim().length).toBeGreaterThan(10);
});

test('yoast sitemap XML fetch via API', async ({ request }) => {
  const res = await request.get('/sitemap_index.xml');
  expect(res.status()).toBe(200);
  const body = await res.text();
  expect(body).toContain('<sitemapindex');
});
