const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('playwright');

const baseUrl = process.argv[2] || 'http://localhost:64101/';
const output = path.resolve(
  'visual-review-matchu/imagenes/qa-ui-responsive-final',
);
fs.mkdirSync(output, { recursive: true });

async function main() {
  const browser = await chromium.launch({ channel: 'chrome', headless: true });
  const captures = [];
  try {
    for (const theme of ['sweet-love', 'romantic-night']) {
      for (const viewport of [
        { name: 'escritorio', width: 1440, height: 1000 },
        { name: 'tablet', width: 768, height: 1024 },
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
        await page.waitForTimeout(1200);
        const file = path.join(output, `login-${theme}-${viewport.name}.png`);
        const image = await page.screenshot({ path: file, fullPage: true });
        if (!response?.ok() || image.length < 10000 || errors.length) {
          throw new Error(`Flutter Web no se renderizó correctamente: ${file}; errores=${errors.join(' | ')}`);
        }
        captures.push({
          page: 'login',
          theme,
          viewport: viewport.name,
          http: response.status(),
          file,
          bytes: image.length,
          pageErrors: errors.length,
        });
        const registerPoint = viewport.width >= 1200
          ? { x: 1015, y: 727 }
          : viewport.width >= 600
          ? { x: Math.round(viewport.width / 2), y: 740 }
          : { x: Math.round(viewport.width / 2), y: 649 };
        await page.mouse.click(registerPoint.x, registerPoint.y);
        await page.waitForTimeout(900);
        const registration = await page.screenshot({
          path: path.join(output, `registro-${theme}-${viewport.name}.png`),
          fullPage: true,
        });
        if (registration.length < 10000 || errors.length) {
          throw new Error(`Registro Flutter no se renderizó correctamente: ${theme}/${viewport.name}`);
        }
        captures.push({
          page: 'registro',
          theme,
          viewport: viewport.name,
          http: response.status(),
          file: path.join(output, `registro-${theme}-${viewport.name}.png`),
          bytes: registration.length,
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
