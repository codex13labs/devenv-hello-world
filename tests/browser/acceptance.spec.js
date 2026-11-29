// SPDX-License-Identifier: MIT
/* global process */

import AxeBuilder from '@axe-core/playwright';
import { expect, test } from '@playwright/test';

const phase = process.env.E2E_PHASE ?? 'healthy';
const screenshotDirectory =
  process.env.SCREENSHOT_DIR ?? '/repo/docs/assets/screenshots';

async function screenshot(page, identifier, options = {}) {
  await page.screenshot({
    path: `${screenshotDirectory}/${identifier}.png`,
    animations: 'disabled',
    ...options,
  });
}

async function expectReady(page) {
  await expect(page.locator('#app-status')).toContainText('Alive');
  await expect(page.locator('#db-status')).toContainText('Ready');
  await expect(page.locator('#increment')).toBeEnabled();
}

test.describe('healthy playground', () => {
  test.skip(phase !== 'healthy', `healthy phase only; current phase is ${phase}`);

  test('renders live status, runtime data, and a persistent counter', async ({
    page,
  }) => {
    await page.goto('/');
    await expect(page).toHaveTitle('Hello Developer — Codex 13 Labs');
    await expect(page.getByRole('heading', { level: 1 })).toHaveText(
      'Hello, Developer!',
    );
    await expectReady(page);
    await expect(page.locator('#app-status')).toHaveAttribute('aria-live', 'polite');
    await expect(page.locator('#db-status')).toHaveAttribute('aria-live', 'polite');
    await expect(page.locator('#info-node')).not.toHaveText('Loading…');
    await expect(page.locator('#counter')).toHaveText(/^\d+$/u);

    await screenshot(page, 'APP-S01-initial-playground', { fullPage: true });
    await screenshot(page, 'APP-S02-runtime-readiness', {
      clip: { x: 112, y: 550, width: 1216, height: 465 },
    });

    const counter = page.locator('#counter');
    const before = Number(await counter.textContent());
    await screenshot(page, 'APP-S03-counter-before', {
      clip: { x: 112, y: 805, width: 600, height: 410 },
    });
    await page.locator('#increment').click();
    await expect(counter).toHaveText(String(before + 1));
    await screenshot(page, 'APP-S04-counter-after', {
      clip: { x: 112, y: 805, width: 600, height: 410 },
    });

    await page.reload();
    await expectReady(page);
    await expect(counter).toHaveText(String(before + 1));
    await screenshot(page, 'APP-S05-counter-persisted', {
      clip: { x: 112, y: 805, width: 600, height: 410 },
    });
  });

  test('supports keyboard focus and has no serious automated accessibility findings', async ({
    page,
  }) => {
    await page.goto('/');
    await expectReady(page);
    await page.keyboard.press('Tab');
    await expect(page.locator('.skip-link')).toBeFocused();
    await screenshot(page, 'APP-S09-keyboard-focus', { fullPage: true });

    const accessibility = await new AxeBuilder({ page })
      .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa'])
      .analyze();
    expect(
      accessibility.violations.filter(({ impact }) =>
        ['critical', 'serious'].includes(impact ?? ''),
      ),
    ).toEqual([]);
  });

  test('presents a network failure and recovers after connectivity returns', async ({
    context,
    page,
  }) => {
    await page.goto('/');
    await expectReady(page);
    await context.setOffline(true);
    await page.locator('#refresh').click();
    await expect(page.locator('#app-status')).toContainText('Unavailable');
    await expect(page.locator('#db-status')).toContainText('Not ready');
    await expect(page.locator('#increment')).toBeDisabled();

    await context.setOffline(false);
    await page.locator('#refresh').click();
    await expectReady(page);
  });

  test('presents a failed counter update without losing the displayed value', async ({
    page,
  }) => {
    await page.goto('/');
    await expectReady(page);
    const counter = page.locator('#counter');
    const before = await counter.textContent();
    await page.route('**/api/counter/increment', async (route) => {
      await route.fulfill({
        status: 503,
        contentType: 'application/json',
        body: JSON.stringify({
          error: {
            code: 'DATABASE_UNAVAILABLE',
            message: 'The counter is temporarily unavailable.',
          },
        }),
      });
    });

    await page.locator('#increment').click();
    await expect(page.locator('#message')).toContainText(
      'The counter is temporarily unavailable.',
    );
    await expect(counter).toHaveText(before);
    await expect(page.locator('#increment')).toBeEnabled();
  });

  test('keeps the representative mobile layout readable', async ({ page }) => {
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto('/');
    await expectReady(page);
    const statusCards = page.locator('.status-card');
    await expect(statusCards).toHaveCount(2);
    const firstBox = await statusCards.nth(0).boundingBox();
    const secondBox = await statusCards.nth(1).boundingBox();
    expect(firstBox).not.toBeNull();
    expect(secondBox).not.toBeNull();
    expect(secondBox.y).toBeGreaterThanOrEqual(firstBox.y + firstBox.height);
    await screenshot(page, 'APP-S08-mobile', { fullPage: true });
  });
});

test.describe('database outage', () => {
  test.skip(phase !== 'outage', `outage phase only; current phase is ${phase}`);

  test('shows dependency unavailability without hiding application liveness', async ({
    page,
  }) => {
    await page.goto('/');
    await expect(page.locator('#app-status')).toContainText('Alive');
    await expect(page.locator('#db-status')).toContainText('Not ready');
    await expect(page.locator('#counter')).toHaveText('—');
    await expect(page.locator('#increment')).toBeDisabled();
    await screenshot(page, 'APP-S06-database-unavailable', { fullPage: true });
  });
});

test.describe('database recovery', () => {
  test.skip(phase !== 'recovery', `recovery phase only; current phase is ${phase}`);

  test('returns to a usable state after MySQL recovers', async ({ page }) => {
    await page.goto('/');
    await expectReady(page);
    await expect(page.locator('#counter')).toHaveText(/^\d+$/u);
    await screenshot(page, 'APP-S07-database-recovery', { fullPage: true });
  });
});
