// Rush of Power v0.3.1 - prints the manual's HTML pages to PDF with Chromium (Playwright).
// Usage: node tools/manual_pdf.js <cover.html> <cover.pdf> <body.html> <body.pdf> <paper.html> <paper.pdf>
const { chromium } = require('playwright');

(async () => {
  const [coverHtml, coverPdf, bodyHtml, bodyPdf, paperHtml, paperPdf] = process.argv.slice(2);
  const browser = await chromium.launch();
  const page = await browser.newPage();
  const common = { format: 'A5', printBackground: true, preferCSSPageSize: false };
  await page.goto('file://' + coverHtml, { waitUntil: 'load' });
  await page.pdf({ ...common, path: coverPdf, margin: { top: '0', bottom: '0', left: '0', right: '0' } });
  await page.goto('file://' + paperHtml, { waitUntil: 'load' });
  await page.pdf({ ...common, path: paperPdf, margin: { top: '0', bottom: '0', left: '0', right: '0' } });
  await page.goto('file://' + bodyHtml, { waitUntil: 'load' });
  await page.pdf({
    ...common, path: bodyPdf, displayHeaderFooter: true,
    headerTemplate: '<div></div>',
    footerTemplate: '<div style="width:100%;font-family:\'JetBrains Mono\',monospace;font-size:6.5pt;letter-spacing:0.12em;color:#8a3a2c;text-align:center;">RUSH OF POWER &#183; BRIEFING MANUAL &#183; <span class="pageNumber"></span></div>',
    margin: { top: '15mm', bottom: '16mm', left: '14mm', right: '14mm' },
  });
  await browser.close();
})();
