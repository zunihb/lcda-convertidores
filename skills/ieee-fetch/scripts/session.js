// Sesion headed continua: abre IEEE, espera login del usuario (centinela
// /tmp/ieee_go), verifica acceso y descarga PDFs de los arnumbers dados.
// Uso: node session.js <arnumber> [<arnumber> ...]
const { chromium } = require('playwright');
const path = require('path');
const fs = require('fs');

(async () => {
  const ars = process.argv.slice(2);
  const profileDir = path.join(__dirname, 'profile');
  const outDir = path.join(__dirname, '..', 'refs');
  if (!fs.existsSync(outDir)) fs.mkdirSync(outDir, { recursive: true });
  const go = '/tmp/ieee_go';
  if (fs.existsSync(go)) fs.unlinkSync(go);

  const ctx = await chromium.launchPersistentContext(profileDir, {
    headless: false, channel: 'chrome', viewport: null, args: ['--start-maximized'],
  });
  const page = ctx.pages()[0] || await ctx.newPage();
  await page.goto('https://ieeexplore.ieee.org/Xplore/home.jsp',
    { waitUntil: 'domcontentloaded', timeout: 90000 }).catch(() => {});

  console.log('READY :: inicia sesion (Institutional Sign In / SSO universidad, o conecta tu VPN).');
  console.log('Cuando estes adentro, avisa (se creara /tmp/ieee_go).');

  for (let i = 0; i < 1800; i++) {            // espera hasta 30 min
    if (fs.existsSync(go)) break;
    await page.waitForTimeout(1000);
  }
  console.log('GO :: verificando acceso...');

  await page.goto('https://ieeexplore.ieee.org/document/' + ars[0],
    { waitUntil: 'networkidle', timeout: 90000 }).catch(() => {});
  await page.waitForTimeout(2000);
  const txt = await page.evaluate(() => document.body.innerText).catch(() => '');
  const signedOut = /Personal Sign In/i.test(txt) && !/Sign Out/i.test(txt);
  const access = /Access provided by|provided by your|Download PDF|Full Text Views/i.test(txt);
  console.log('ESTADO:', signedOut ? 'NO logueado' : 'logueado', '| acceso PDF:', access ? 'posible' : 'incierto');

  for (const ar of ars) {
    try {
      await page.goto('https://ieeexplore.ieee.org/stamp/stamp.jsp?tp=&arnumber=' + ar,
        { waitUntil: 'networkidle', timeout: 90000 }).catch(() => {});
      await page.waitForTimeout(1500);
      let pdfUrl = await page.evaluate(() => {
        const f = document.querySelector('iframe');
        return f ? f.src : null;
      });
      console.log(`AR ${ar} | pdfFrame: ${pdfUrl}`);
      if (pdfUrl && /getPDF|\.pdf|ielx/i.test(pdfUrl)) {
        const resp = await ctx.request.get(pdfUrl, { timeout: 90000 });
        const ct = resp.headers()['content-type'] || '';
        const buf = await resp.body();
        const out = path.join(outDir, 'IEEE_' + ar + '.pdf');
        fs.writeFileSync(out, buf);
        const ok = ct.includes('pdf') && buf.length > 20000;
        console.log(`   -> ${out} | ${buf.length} bytes | ct=${ct} | ${ok ? 'OK PDF' : 'REVISAR (no parece PDF)'}`);
      } else {
        console.log('   -> no se hallo URL de PDF (acceso restringido o estructura distinta)');
      }
    } catch (e) { console.log('FAIL', ar, e.message); }
  }
  await ctx.close();
  console.log('DONE');
})().catch(e => { console.error('ERR', e); process.exit(1); });
