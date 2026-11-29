// SPDX-License-Identifier: MIT
/* global process */

import { defineConfig } from '@playwright/test';

export default defineConfig({
  testDir: '.',
  testMatch: 'acceptance.spec.js',
  fullyParallel: false,
  workers: 1,
  retries: 0,
  timeout: 30_000,
  expect: { timeout: 8_000 },
  outputDir: '../../dist/browser/test-results',
  reporter: [['list'], ['json', { outputFile: '../../dist/browser/results.json' }]],
  use: {
    baseURL: process.env.APP_URL ?? 'http://dev:3000',
    browserName: 'chromium',
    colorScheme: 'light',
    locale: 'en-US',
    screenshot: 'only-on-failure',
    trace: 'retain-on-failure',
    viewport: { width: 1440, height: 1024 },
  },
});
