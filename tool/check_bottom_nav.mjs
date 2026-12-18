// Checks that the preview bottom nav stays flush with the phone bottom.
// Run: npm run check:bottom-nav
// Optional: set BASE_URL to test a deployed preview instead of preview/index.html.
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { extname, join, normalize, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { chromium } from 'playwright';

const root = resolve(fileURLToPath(new URL('..', import.meta.url)));
const previewDir = join(root, 'preview');
const tolerancePx = 1;
const contentTypes = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.png': 'image/png',
  '.ttf': 'font/ttf',
  '.svg': 'image/svg+xml',
};

function startPreviewServer() {
  return new Promise((resolveServer) => {
    const server = createServer(async (req, res) => {
      try {
        const pathname = decodeURIComponent(new URL(req.url, 'http://127.0.0.1').pathname);
        const relative = normalize(pathname === '/' ? 'index.html' : pathname.slice(1));
        if (relative.startsWith('..')) {
          res.writeHead(403).end('Forbidden');
          return;
        }
        const body = await readFile(join(previewDir, relative));
        res.writeHead(200, { 'content-type': contentTypes[extname(relative)] ?? 'application/octet-stream' });
        res.end(body);
      } catch {
        res.writeHead(404).end('Not found');
      }
    });
    server.listen(0, '127.0.0.1', () => {
      resolveServer({ server, url: `http://127.0.0.1:${server.address().port}/` });
    });
  });
}

async function measure(page, screen) {
  return page.evaluate((name) => {
    const phone = document.querySelector('.phone').getBoundingClientRect();
    const scroller = document.querySelector(`#screen-${name}`);
    const nav = scroller.querySelector('.bottom-nav').getBoundingClientRect();
    return {
      phoneBottom: phone.bottom,
      navBottom: nav.bottom,
      navHeight: nav.height,
      scrollTop: scroller.scrollTop,
      scrollHeight: scroller.scrollHeight,
      clientHeight: scroller.clientHeight,
    };
  }, screen);
}

function assertFlush(label, metrics, failures) {
  const gap = metrics.phoneBottom - metrics.navBottom;
  const ok = metrics.navHeight > 0 && Math.abs(gap) <= tolerancePx;
  if (!ok) {
    failures.push(`${label}: nav is ${gap.toFixed(2)}px above phone bottom`);
  }
  console.log(`${ok ? 'PASS' : 'FAIL'} ${label} (gap ${gap.toFixed(2)}px)`);
}

async function scrollScreen(page, screen, position) {
  await page.evaluate(
    ({ name, where }) => {
      const scroller = document.querySelector(`#screen-${name}`);
      scroller.scrollTop = where === 'bottom' ? scroller.scrollHeight : (scroller.scrollHeight - scroller.clientHeight) / 2;
      return new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve)));
    },
    { name: screen, where: position },
  );
}

const local = process.env.BASE_URL ? null : await startPreviewServer();
const baseUrl = process.env.BASE_URL ?? local.url;
const browser = await chromium.launch();
const failures = [];

try {
  const page = await browser.newPage({ viewport: { width: 1280, height: 1000 } });
  await page.goto(baseUrl, { waitUntil: 'networkidle' });

  for (const screen of ['home', 'search']) {
    await page.click(`.screen-tabs button[data-screen="${screen}"]`);
    await page.waitForSelector(`#screen-${screen}.active`);
    // Wait for the screen fade animation (0.28s) so the nav is at rest.
    await page.waitForTimeout(350);

    assertFlush(`${screen} at top`, await measure(page, screen), failures);

    await scrollScreen(page, screen, 'middle');
    assertFlush(`${screen} at middle`, await measure(page, screen), failures);

    await scrollScreen(page, screen, 'bottom');
    assertFlush(`${screen} at bottom`, await measure(page, screen), failures);
  }
} finally {
  await browser.close();
  local?.server.close();
}

if (failures.length > 0) {
  console.error(`\nBottom nav check failed:\n- ${failures.join('\n- ')}`);
  process.exit(1);
}
console.log('\nBottom nav stays flush with the phone bottom on Home and Search.');
