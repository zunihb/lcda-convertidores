// Fase B: reusa el perfil autenticado (./profile) para abrir papers IEEE,
// verificar acceso y descargar el PDF a ../refs/IEEE_<arnumber>.pdf
// Uso: node fetch.js <arnumber> [<arnumber> ...]
const { chromium } = require('playwright');
const path = require('path');
const fs = require('fs');

(async () => {
  const ars = process.argv.slice(2);
  const profileDir = path.join(__dirname, 'profile');
  const outDir = path.join(__dirname, '..', 'refs');
  if (!fs.existsSync(outDir)) fs.mkdirSync(outDir, { recursive: true });

  const ctx = await chromium.launchPersistentContext(profileDir, {
    headless: true, channel: 'chrome',
  });
  const page = await ctx.newPage();

  // chequeo de sesion
  await page.goto('https://ieeexplore.ieee.org/document/' + ars[0],
    { waitUntil: 'domcontentloaded', timeout: 60000 }).catch(() => {});
  const txt = await page.evaluate(() => document.body.innerText).catch(() => '');
  const authed = /Sign Out|Access provided by|My Settings|Institutional Sign In failed|Personal Account/i.test(txt)
                 || /provided by/i.test(txt);
  console.log('AUTH_HINT:', authed ? 'parece LOGUEADO' : 'INCIERTO (revisar)');

  for (const ar of ars) {
    try {
      await page.goto('https://ieeexplore.ieee.org/document/' + ar,
        { waitUntil: 'domcontentloaded', timeout: 60000 });
      const title = await page.title();

      // intenta ubicar el PDF via el visor stamp
      await page.goto('https://ieeexplore.ieee.org/stamp/stamp.jsp?tp=&arnumber=' + ar,
        { waitUntil: 'domcontentloaded', timeout: 60000 }).catch(() => {});
      let pdfUrl = await page.evaluate(() => {
        const f = document.querySelector('iframe');
        return f ? f.src : null;
      });
      console.log(`AR ${ar} | titulo: ${title} | pdfFrame: ${pdfUrl}`);

      if (pdfUrl) {
        const resp = await ctx.request.get(pdfUrl, { timeout: 60000 });
        const ct = resp.headers()['content-type'] || '';
        const buf = await resp.body();
        const out = path.join(outDir, 'IEEE_' + ar + '.pdf');
        fs.writeFileSync(out, buf);
        console.log(`   -> guardado ${out} | ${buf.length} bytes | ct=${ct}`);
      } else {
        console.log('   -> sin iframe PDF (puede requerir clic o acceso distinto)');
      }
    } catch (e) {
      console.log('FAIL', ar, e.message);
    }
  }
  await ctx.close();
  console.log('DONE');
})().catch(e => { console.error('ERR', e); process.exit(1); });
