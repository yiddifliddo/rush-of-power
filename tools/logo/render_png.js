// Rush of Power v0.3.2 - renders an SVG (or HTML) file to PNG with Chromium (Playwright).
// Usage: node tools/logo/render_png.js <file.svg> <out.png> [width] [height] [scale]
// The PNG is width x height x scale pixels, with a transparent background.
const { chromium } = require('playwright');
(async () => {
  const [svg, png, w, h, s] = process.argv.slice(2);
  const width = parseInt(w || '1600'), height = parseInt(h || '900');
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width, height }, deviceScaleFactor: parseFloat(s || '1') });
  await page.goto('file://' + svg);
  await page.screenshot({ path: png, omitBackground: true });
  await browser.close();
})();
