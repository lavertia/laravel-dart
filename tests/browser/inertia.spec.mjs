import { expect, test } from '@playwright/test';

// Simulate a page opened before an asset deployment. Both the client page state
// and its naturally generated request header must carry the old version. Merely
// rewriting an outbound header leaves page.version current and tests an ordinary
// location redirect rather than the client's version-change branch.
async function seedStalePageVersion(page, version) {
  let seeded = false;
  await page.route('**/inertia', async (route) => {
    if (seeded || !route.request().isNavigationRequest()) {
      await route.continue();
      return;
    }
    seeded = true;
    const response = await route.fetch();
    const html = await response.text();
    const pattern = /(<script data-page="app" type="application\/json">)([\s\S]*?)(<\/script>)/;
    expect(html).toMatch(pattern);
    const body = html.replace(pattern, (_, open, json, close) => {
      const initialPage = JSON.parse(json);
      expect(initialPage.version).not.toBe(version);
      initialPage.version = version;
      const escaped = JSON.stringify(initialPage)
        .replaceAll('<', '\\u003c').replaceAll('>', '\\u003e').replaceAll('&', '\\u0026');
      return `${open}${escaped}${close}`;
    });
    await route.fulfill({ response, body });
  });
}

test('initial HTML hydrates; links, history and refresh preserve page routing', async ({ page }) => {
  const errors = [];
  page.on('pageerror', (error) => errors.push(error.message));
  const initial = await page.goto('/inertia');
  expect(initial.status()).toBe(200);
  await expect(page.getByRole('heading', { name: 'Laravel Dart meets Inertia.' })).toBeVisible();
  await expect(page.getByText('Deferred props', { exact: true })).toBeVisible();
  await page.evaluate(() => { window.__inertiaBrowserMarker = 'same-document'; });
  await page.getByRole('link', { name: 'About', exact: true }).click();
  await expect(page).toHaveURL(/\/inertia\/about$/);
  await expect(page.getByRole('heading', { name: 'Inertia integration' })).toBeVisible();
  expect(await page.evaluate(() => window.__inertiaBrowserMarker)).toBe('same-document');
  await page.goBack();
  await expect(page.getByRole('heading', { name: 'Laravel Dart meets Inertia.' })).toBeVisible();
  await page.reload();
  await expect(page.getByText('Deferred props', { exact: true })).toBeVisible();
  expect(errors).toEqual([]);
});

test('partial reload requests and updates only the selected prop', async ({ page }) => {
  await page.goto('/inertia');
  await expect(page.getByText('Deferred props', { exact: true })).toBeVisible();
  const initial = await page.getByTestId('server-time').textContent();
  const responsePromise = page.waitForResponse((response) => response.request().headers()['x-inertia-partial-data'] === 'serverTime');
  await page.getByRole('button', { name: 'Refresh server time' }).click();
  const response = await responsePromise;
  expect(response.status()).toBe(200);
  const json = await response.json();
  expect(Object.keys(json.props).sort()).toEqual(['errors', 'serverTime']);
  await expect(page.getByTestId('server-time')).not.toHaveText(initial);
  await expect(page.getByText('Deferred props', { exact: true })).toBeVisible();
});

test('JSON form uses server errors, keeps input, and follows successful 303 redirects', async ({ page }) => {
  await page.goto('/inertia/form');
  await page.getByLabel('Your name').fill('A');
  const invalidPromise = page.waitForResponse((response) => response.request().method() === 'POST' && response.url().includes('/inertia/form'));
  await page.getByRole('button', { name: 'Validate name' }).click();
  expect((await invalidPromise).status()).toBe(303);
  await expect(page.getByRole('alert')).toHaveText('Enter a name between 2 and 80 characters.');
  await expect(page.getByLabel('Your name')).toHaveValue('A');
  await expect(page).toHaveURL(/invalid=name$/);
  await page.getByLabel('Your name').fill('Ada Lovelace');
  const validPromise = page.waitForResponse((response) => response.request().method() === 'POST' && response.url().includes('/inertia/form'));
  await page.getByRole('button', { name: 'Validate name' }).click();
  expect((await validPromise).status()).toBe(303);
  await expect(page.getByRole('status')).toHaveText('Validation passed. No personal data was stored.');
  await expect(page.getByRole('alert')).toHaveCount(0);
  await expect(page).toHaveURL(/saved=1$/);
});

test('a stale asset version causes a real document reload', async ({ page }) => {
  const staleVersion = 'stale-client-version';
  await seedStalePageVersion(page, staleVersion);
  await page.goto('/inertia');
  await expect(page.getByTestId('server-time')).toBeVisible();
  await page.evaluate(() => { window.__inertiaBrowserMarker = 'before-version-change'; });
  const conflictPromise = page.waitForResponse((response) =>
    response.status() === 409 && new URL(response.url()).pathname === '/inertia/about');
  await page.getByRole('link', { name: 'About', exact: true }).click();
  const conflict = await conflictPromise;
  expect(conflict.request().headers()['x-inertia-version']).toBe(staleVersion);
  expect(conflict.headers()['x-inertia-version']).toBeTruthy();
  expect(conflict.headers()['x-inertia-version']).not.toBe(staleVersion);
  expect(conflict.headers()['x-inertia-location']).toBe('/inertia/about');
  expect(conflict.headers()['x-inertia']).toBeUndefined();
  await expect(page.getByRole('heading', { name: 'Inertia integration' })).toBeVisible();
  expect(await page.evaluate(() => window.__inertiaBrowserMarker)).toBeUndefined();
});

test('an async reload reports a version change without interrupting the document', async ({ page }) => {
  const staleVersion = 'stale-async-client';
  await seedStalePageVersion(page, staleVersion);
  await page.goto('/inertia');
  await expect(page.getByTestId('server-time')).toBeVisible();
  await page.evaluate(() => {
    window.__inertiaBrowserMarker = 'async-document';
    window.__inertiaVersionChanged = false;
    document.addEventListener('inertia:location', (event) => {
      window.__inertiaVersionChanged = event.detail.versionChange;
    });
  });
  const before = await page.getByTestId('server-time').textContent();
  const responsePromise = page.waitForResponse((response) =>
    response.status() === 409 && response.request().headers()['x-inertia-partial-data'] === 'serverTime');
  await page.getByRole('button', { name: 'Refresh server time' }).click();
  const response = await responsePromise;
  expect(response.request().headers()['x-inertia-version']).toBe(staleVersion);
  expect(response.headers()['x-inertia-version']).toBeTruthy();
  expect(response.headers()['x-inertia-version']).not.toBe(staleVersion);
  await expect.poll(() => page.evaluate(() => window.__inertiaVersionChanged)).toBe(true);
  expect(await page.evaluate(() => window.__inertiaBrowserMarker)).toBe('async-document');
  await expect(page.getByTestId('server-time')).toHaveText(before);
});
