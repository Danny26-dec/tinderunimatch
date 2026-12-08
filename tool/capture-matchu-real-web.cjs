const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const { chromium } = require('playwright');

const baseUrl = process.argv[2] || 'http://localhost:64101/';
const output = path.resolve('visual-review-matchu/imagenes');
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
        await context.addInitScript(dark => localStorage.setItem('flutter.darkTheme', String(dark)), theme === 'romantic-night');
        const page = await context.newPage();
        const errors = [];
        page.on('pageerror', error => errors.push(error.message));
        const response = await page.goto(baseUrl, { waitUntil: 'domcontentloaded', timeout: 45000 });
        await page.waitForFunction(() => document.querySelector('flutter-view flt-glass-pane'), { timeout: 60000 });
        await page.waitForTimeout(1600);
        const loginPath = path.join(output, `captura-real-login-${theme}-${viewport.name}.png`);
        const loginImage = await page.screenshot({ path: loginPath, fullPage: true });
        if (!response?.ok() || loginImage.length < 10000) throw new Error(`Login capture was not rendered: ${loginPath}`);
        captures.push({ screen: 'login', theme, viewport: viewport.name, http: response.status(), file: path.basename(loginPath), bytes: loginImage.length, pageErrors: errors.length });

        await page.mouse.click(viewport.name === 'desktop' ? 1015 : 195, viewport.name === 'desktop' ? 727 : 585);
        await page.waitForTimeout(800);
        const registrationPath = path.join(output, `captura-real-registro-${theme}-${viewport.name}.png`);
        const registrationImage = await page.screenshot({ path: registrationPath, fullPage: true });
        if (crypto.createHash('sha256').update(loginImage).digest('hex') === crypto.createHash('sha256').update(registrationImage).digest('hex')) {
          throw new Error(`Registration did not open in Flutter: ${viewport.name}/${theme}.`);
        }
        captures.push({ screen: 'registro', theme, viewport: viewport.name, http: response.status(), file: path.basename(registrationPath), bytes: registrationImage.length, pageErrors: errors.length });
        await context.close();
      }
    }
  } finally {
    await browser.close();
  }
  console.log(JSON.stringify({ target: new URL(baseUrl).origin, project: 'base-af85d', emulatorFlag: false, captures }, null, 2));
  if (captures.some(capture => capture.pageErrors !== 0)) process.exitCode = 1;
}

main().catch(error => {
  console.error(`Capture failed: ${error.message}`);
  process.exitCode = 1;
});
