const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const sharp = require('sharp');
const { chromium } = require('playwright');

const baseUrl = process.argv[2] || 'http://127.0.0.1:64091/';
const outputDir = path.resolve('build/visual');
fs.mkdirSync(outputDir, { recursive: true });

async function main() {
  const browser = await chromium.launch({ channel: 'chrome', headless: true });
  const results = [];
  try {
    for (const mode of ['sweet-love', 'romantic-night']) {
      for (const viewport of [
        { name: 'desktop', width: 1440, height: 1000 },
        { name: 'mobile', width: 390, height: 844 },
      ]) {
        const context = await browser.newContext({ viewport });
        await context.addInitScript((dark) => {
          localStorage.setItem('flutter.darkTheme', String(dark));
        }, mode === 'romantic-night');
        const page = await context.newPage();
        const errors = [];
        page.on('pageerror', (error) => errors.push(error.message));
        page.on('console', (message) => {
          if (message.type() === 'error') errors.push(message.text());
        });
        const response = await page.goto(baseUrl, { waitUntil: 'domcontentloaded' });
        await page.locator('flutter-view').waitFor({ state: 'attached', timeout: 60000 });
        await page.waitForFunction(
          () => document.querySelector('flutter-view canvas, flutter-view flt-glass-pane'),
          { timeout: 60000 },
        );
        await page.waitForTimeout(2500);
        const metrics = await page.evaluate(() => ({
          title: document.title,
          viewport: { width: innerWidth, height: innerHeight },
          document: { width: document.documentElement.scrollWidth, height: document.documentElement.scrollHeight },
          flutterViewCount: document.querySelectorAll('flutter-view').length,
          localTheme: localStorage.getItem('flutter.darkTheme'),
        }));
        const capture = async (screen) => {
          const file = path.join(outputDir, `${screen}-${mode}-${viewport.name}.png`);
          const image = await page.screenshot({ path: file, fullPage: true });
          const stats = await sharp(image).stats();
          const nonBlank = stats.channels.some((channel) => channel.stdev > 5);
          results.push({
            screen,
            mode,
            viewport: viewport.name,
            status: response?.status() ?? null,
            screenshot: file,
            ...metrics,
            nonBlank,
            sha256: crypto.createHash('sha256').update(image).digest('hex'),
            horizontalOverflow: metrics.document.width > metrics.viewport.width,
            errors: [...errors],
          });
          if (!nonBlank) throw new Error(`Blank Flutter capture: ${file}`);
        };
        await capture('login');
        await page.mouse.click(viewport.name === 'desktop' ? 1015 : 195, viewport.name === 'desktop' ? 727 : 585);
        await page.waitForTimeout(900);
        await capture('registro');
        await context.close();
      }
    }
    console.log(JSON.stringify({ target: new URL(baseUrl).origin, results }, null, 2));
    if (results.some((result) => result.status !== 200 || result.errors.length || result.horizontalOverflow || !result.nonBlank)) {
      process.exitCode = 1;
    }
  } finally {
    await browser.close();
  }
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
