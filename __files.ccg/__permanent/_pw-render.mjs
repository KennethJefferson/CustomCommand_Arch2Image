// Headless HTML -> PNG via Playwright Chromium.
// Usage: node _pw-render.mjs --html <path> --out <path> [--width 1280] [--scale 2]
// Exit codes: 0 ok | 2 bad args/missing html | 3 playwright not found | 1 render error
import { createRequire } from 'node:module';
import { pathToFileURL } from 'node:url';
import { execSync } from 'node:child_process';
import { existsSync, mkdirSync } from 'node:fs';
import path from 'node:path';

function arg(name, def) {
  const i = process.argv.indexOf(`--${name}`);
  return i !== -1 && i + 1 < process.argv.length ? process.argv[i + 1] : def;
}

// Locate the globally-installed playwright across the roots npm may use on Windows/nvm4w.
function resolvePlaywrightEntry() {
  const roots = [];
  try { roots.push(execSync('npm root -g', { encoding: 'utf8' }).trim()); } catch {}
  if (process.env.APPDATA) roots.push(path.join(process.env.APPDATA, 'npm', 'node_modules'));
  try { roots.push(path.join(execSync('npm prefix -g', { encoding: 'utf8' }).trim(), 'node_modules')); } catch {}
  for (const r of roots) {
    if (r && existsSync(path.join(r, 'playwright', 'package.json'))) {
      const req = createRequire(pathToFileURL(path.join(r, 'x.js')));
      return req.resolve('playwright');
    }
  }
  return null;
}

const html = arg('html');
const out = arg('out');
const width = parseInt(arg('width', '1280'), 10);
const scale = parseInt(arg('scale', '2'), 10);

if (!html || !out) { console.error('_pw-render: --html and --out are required'); process.exit(2); }
if (!existsSync(html)) { console.error(`_pw-render: html not found: ${html}`); process.exit(2); }

const entry = resolvePlaywrightEntry();
if (!entry) { console.error('_pw-render: playwright not found in any global node_modules root'); process.exit(3); }

const mod = await import(pathToFileURL(entry).href);
const chromium = mod.chromium || (mod.default && mod.default.chromium);
if (!chromium) { console.error('_pw-render: could not obtain chromium from playwright module'); process.exit(3); }

const outDir = path.dirname(path.resolve(out));
if (outDir && !existsSync(outDir)) mkdirSync(outDir, { recursive: true });

const url = pathToFileURL(path.resolve(html)).href;

let browser;
try {
  browser = await chromium.launch({ headless: true });
  const page = await browser.newPage({
    viewport: { width, height: 1024 },
    deviceScaleFactor: scale,
  });
  await page.goto(url, { waitUntil: 'networkidle', timeout: 30000 });
  // Best-effort font settle (do not fail the render if fonts hang).
  try { await page.evaluate(() => document.fonts && document.fonts.ready); } catch {}

  const el = await page.$('#report-container');
  if (el) {
    await el.screenshot({ path: out });
  } else {
    await page.screenshot({ path: out, fullPage: true });
  }
  console.log(path.resolve(out));
  await browser.close();
  process.exit(0);
} catch (err) {
  if (browser) { try { await browser.close(); } catch {} }
  console.error(`_pw-render: ${err && err.message ? err.message : err}`);
  process.exit(1);
}
