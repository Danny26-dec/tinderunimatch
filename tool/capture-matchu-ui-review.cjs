const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('playwright');

const baseUrl = process.argv[2] || 'http://localhost:64101/';
const output = path.resolve(
  'visual-review-matchu/imagenes/qa-ui-2026-12-01',
);
fs.mkdirSync(output, { recursive: true });

async function main() {
  const browser = await chromium.launch({ channel: 'chrome', headless: true });
  const captures = [];
  try {
    for (const theme of ['sweet-love', 'romantic-night']) {
      for (const viewport of [
        { name: 'desktop', width: 1440, height: 1000 },
        { name: 'movil', width: 390, height: 844 },
      ]) {
        const context = await browser.newContext({ viewport });
        await context.addInitScript(
          dark => localStorage.setItem('flutter.darkTheme', String(dark)),
          theme === 'romantic-night',
        );
        const page = await context.newPage();
        const errors = [];
        page.on('pageerror', error => errors.push(error.message));
        const response = await page.goto(baseUrl, {
          waitUntil: 'domcontentloaded',
          timeout: 45000,
        });
        await page.waitForFunction(
          () => document.querySelector('flutter-view flt-glass-pane, flutter-view canvas'),
          { timeout: 60000 },
        );
        await page.waitForTimeout(1500);
        const file = path.join(output, `login-${theme}-${viewport.name}.png`);
        const image = await page.screenshot({ path: file, fullPage: true });
        if (!response?.ok() || image.length < 10000 || errors.length) {
          throw new Error(`Login no se renderizó correctamente: ${file}`);
        }
        captures.push({
          theme,
          viewport: viewport.name,
          http: response.status(),
          file,
          bytes: image.length,
          pageErrors: errors.length,
        });
        await context.close();
      }
    }
  } finally {
    await browser.close();
  }
  console.log(JSON.stringify({ target: new URL(baseUrl).origin, captures }, null, 2));
}

main().catch(error => {
  console.error(`Captura Flutter fallida: ${error.message}`);
  process.exitCode = 1;
});
