const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const { chromium } = require('playwright');

const seedSource = fs.readFileSync(path.resolve('tool/seed-matchu-emulator.cjs'), 'utf8');
const password = seedSource.match(/const studentPassword = '([^']+)'/)?.[1];
if (!password) throw new Error('Synthetic emulator password fixture was not found.');
const email = 'usuario@matchu.test';
const baseUrl = process.argv[2] || 'http://localhost:64102/';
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
        const authStatuses = [];
        page.on('pageerror', error => errors.push(error.message));
        page.on('response', response => {
          if (/identitytoolkit\.googleapis\.com\/v1\/accounts:signInWithPassword/.test(response.url())) authStatuses.push(response.status());
        });
        const response = await page.goto(baseUrl, { waitUntil: 'domcontentloaded', timeout: 45000 });
        await page.waitForFunction(
          () => document.querySelector('flutter-view flt-glass-pane, flutter-view canvas'),
          { timeout: 60000 },
        );
        await page.waitForTimeout(1200);
        const mobile = viewport.name === 'movil';
        await page.mouse.click(mobile ? 190 : 1000, mobile ? 360 : 503);
        await page.keyboard.type(email);
        await page.mouse.click(mobile ? 190 : 1000, mobile ? 420 : 562);
        await page.keyboard.type(password);
        await page.mouse.click(mobile ? 190 : 1000, mobile ? 520 : 662);
        await page.waitForFunction(
          () => document.querySelector('flutter-view flt-glass-pane, flutter-view canvas'),
          { timeout: 30000 },
        );
        await page.waitForTimeout(3500);
        if (!authStatuses.includes(200)) throw new Error(`QA sign-in was not confirmed for ${theme}/${viewport.name}.`);
        const screenshot = `captura-real-inicio-qa-${theme}-${viewport.name}.png`;
        const file = path.join(output, screenshot);
        const bytes = await page.screenshot({ path: file, fullPage: true });
        if (!response?.ok() || bytes.length < 10000 || errors.length) throw new Error(`Home screen was not rendered cleanly: ${screenshot}.`);
        const homeHash = crypto.createHash('sha256').update(bytes).digest('hex');
        const discoverX = mobile ? 195 : 465;
        const actionY = mobile ? 325 : 381;
        await page.mouse.click(discoverX, actionY);
        await page.waitForTimeout(900);
        const discoverHash = crypto.createHash('sha256').update(await page.screenshot()).digest('hex');
        if (homeHash === discoverHash) throw new Error(`Discover action did not navigate from home: ${theme}/${viewport.name}.`);
        await page.mouse.click(viewport.width * .1, viewport.height - 46);
        await page.waitForTimeout(450);
        await page.mouse.click(mobile ? 195 : 647, mobile ? 375 : 381);
        await page.waitForTimeout(1200);
        const profileHash = crypto.createHash('sha256').update(await page.screenshot()).digest('hex');
        if (homeHash === profileHash || errors.length) throw new Error(`Profile action did not navigate cleanly from home: ${theme}/${viewport.name}.`);
        const body = (await page.locator('body').innerText()).slice(0, 2000);
        captures.push({ theme, viewport: viewport.name, http: response.status(), authHttp: 200, screenshot, bytes: bytes.length, discoverNavigation: true, editProfileNavigation: true, pageErrors: errors.length, accessibilityText: body });
        await context.close();
      }
    }
  } finally {
    await browser.close();
  }
  console.log(JSON.stringify({ environment: 'demo-matchu emulator', testAccount: email, dataWritten: false, captures }, null, 2));
}

main().catch(error => {
  console.error(`Home QA capture failed: ${error.message}`);
  process.exitCode = 1;
});
