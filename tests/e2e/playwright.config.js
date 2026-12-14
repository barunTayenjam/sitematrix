const { defineConfig } = require('@playwright/test');

module.exports = defineConfig({
  use: {
    baseURL: 'https://192.168.31.207:9213/',
    ignoreHTTPSErrors: true,
    viewport: { width: 1280, height: 900 },
    actionTimeout: 30_000,
    navigationTimeout: 45_000,
    screenshot: 'only-on-failure',
    video: 'retain-on-failure',
  },
  workers: 1,
  fullyParallel: false,
  reporter: [['list'], ['json', { outputFile: 'report/results.json' }]],
  retries: 0,
});
