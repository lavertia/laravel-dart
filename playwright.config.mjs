import { defineConfig } from '@playwright/test';

const port = Number(process.env.INERTIA_E2E_PORT || '18086');
const baseURL = `http://127.0.0.1:${port}`;

export default defineConfig({
  testDir: './tests/browser',
  fullyParallel: false,
  workers: 1,
  timeout: 30_000,
  expect: { timeout: 10_000 },
  retries: process.env.CI ? 1 : 0,
  reporter: [['list'], ['html', { open: 'never' }]],
  use: {
    baseURL, browserName: 'chromium', trace: 'retain-on-failure',
    launchOptions: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE
      ? { executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE } : {},
  },
  webServer: {
    command: process.env.INERTIA_E2E_SERVER_COMMAND || 'dart run bin/server.dart serve',
    url: `${baseURL}/up`,
    timeout: 120_000,
    reuseExistingServer: false,
    env: {
      APP_ENV: 'testing', HOST: '127.0.0.1', PORT: String(port),
      DB_CONNECTION: 'disabled', QUEUE_CONNECTION: 'disabled',
      CACHE_STORE: 'memory', MAIL_MAILER: 'disabled', STORAGE_DRIVER: 'local',
      INERTIA_DEMO: 'true', HTTP_WORKERS: process.env.INERTIA_E2E_WORKERS || '1', HTTP_REQUEST_LOG: 'false',
    },
  },
});
