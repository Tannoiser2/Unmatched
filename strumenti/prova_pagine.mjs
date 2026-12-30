// Prova delle pagine leggere in un browser vero: un telefono entra dalla pagina, sceglie posto e
// combattente e gioca (una mossa toccando lo schermo, le altre mandate come farebbe la pagina);
// un secondo telefono è simulato; la pagina TV e il gioco web vengono aperti e fotografati.
//   node strumenti/prova_pagine.mjs http://127.0.0.1:9123 http://127.0.0.1:8080 /tmp/foto
import { createRequire } from 'module';
const require = createRequire('/opt/npm-tools/node_modules/');
const { chromium } = require('playwright');
const [FB, WEB, FOTO] = process.argv.slice(2);
const j = async (m, u, b) => { const r = await fetch(u, { method: m, headers: { 'Content-Type': 'application/json' }, body: b === undefined ? undefined : JSON.stringify(b) }); let d = null; try { d = await r.json(); } catch (e) { } return { ok: r.ok, d }; };
const dormi = (ms) => new Promise((r) => setTimeout(r, ms));
const errori = [];
let stanza = '';
for (let i = 0; i < 120 && !stanza; i++) { const a = (await j('GET', FB + '/_albero')).d; const k = a && a.arena && a.arena.rooms ? Object.keys(a.arena.rooms) : []; if (k.length && a.arena.rooms[k[0]].cfg) stanza = k[0]; else await dormi(500); }
if (!stanza) { console.log('ERRORE: nessuna stanza'); process.exit(1); }
const R = (uid, p) => `${FB}/arena/rooms/${stanza}${p ? '/' + p : ''}.json?auth=${uid}`;
const br = await chromium.launch({ executablePath: '/usr/bin/google-chrome', args: ['--no-sandbox', '--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
// la TV in sala d'attesa
const tv = await br.newPage({ viewport: { width: 1920, height: 1080 } });
tv.on('pageerror', (e) => errori.push('TV: ' + e.message));
await tv.goto(`${WEB}/tv/?stanza=${stanza}&fb=${encodeURIComponent(FB)}`);
await dormi(3500);
await tv.screenshot({ path: FOTO + '/tv_sala.png' });
// il telefono vero
const tel = await br.newPage({ viewport: { width: 390, height: 800 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true });
tel.on('pageerror', (e) => errori.push('telefono: ' + e.message));
await tel.goto(`${WEB}/telefono/?fb=${encodeURIComponent(FB)}`);
await tel.fill('input >> nth=0', 'Stefano');
await tel.fill('input >> nth=1', stanza);
await tel.screenshot({ path: FOTO + '/tel_codice.png' });
await tel.click('button');
await tel.waitForSelector('button.posto', { timeout: 15000 });
await tel.click('button.posto >> nth=0');
await tel.waitForSelector('select.comb', { timeout: 15000 });
await tel.selectOption('select.comb', { index: 3 });
await dormi(1800);
await tel.screenshot({ path: FOTO + '/tel_sala.png' });
const uid0 = await tel.evaluate(() => Arena.io.uid);
// il secondo telefono, simulato
const uid1 = (await j('POST', FB + '/aut/accounts:signUp', {})).d.localId;
await j('PUT', R(uid1, 'seats/1'), { uid: uid1, name: 'Marta', comb: 'unmatchedt_golden_bat', t: { '.sv': 'timestamp' } });
const batti = setInterval(() => j('PATCH', R(uid1, 'seats/1'), { t: { '.sv': 'timestamp' } }), 4000);
let toccato = false, fotoGioco = false, fotoTv = false, finita = false, visti = {}, giri = 0;
while (!finita && giri < 3000) {
  giri++;
  for (const [uid, posto] of [[uid0, 0], [uid1, 1]]) {
    const r = await j('GET', R(uid, 'labels/' + uid));
    if (!r.ok || !r.d) continue;
    const s = JSON.parse(r.d);
    if (s.vincitore >= 0) { finita = true; break; }
    if (!s.attesa || s.attesa.g !== posto || !s.attesa.opz || visti[posto] === s.seq) continue;
    if (posto === 0 && !fotoGioco && s.turno.n >= 3 && s.attesa.tipo === 'azione') { await dormi(1500); await tel.screenshot({ path: FOTO + '/tel_gioco.png' }); fotoGioco = true; }
    if (!fotoTv && s.turno.n >= 4) { await tv.screenshot({ path: FOTO + '/tv_gioco.png' }); fotoTv = true; }
    if (posto === 0 && !toccato && s.attesa.tipo === 'azione' && s.turno.n >= 3) {
      // una mossa fatta davvero toccando il pulsante sulla pagina
      await dormi(1200);
      const b = tel.locator('#tasti button', { hasText: 'Manovra' });
      if (await b.count()) { await b.first().click(); toccato = true; visti[posto] = s.seq; await dormi(800); continue; }
    }
    visti[posto] = s.seq;
    const opz = s.attesa.opz;
    let i = opz.findIndex((o) => o.t === 'attacco');
    if (i < 0 || Math.random() < 0.3) i = Math.floor(Math.random() * opz.length);
    if (s.attesa.tipo === 'mov' && Math.random() < 0.5) i = 0;
    await j('PUT', R(uid, 'acts/' + Date.now() + String(100 + Math.floor(Math.random() * 900))), { s: posto, k: 'm', v: s.seq + ':' + i });
  }
  await dormi(120);
}
clearInterval(batti);
await dormi(1500);
await tel.screenshot({ path: FOTO + '/tel_fine.png' });
await tv.screenshot({ path: FOTO + '/tv_fine_canvas.png' });
if (!toccato) errori.push('nessuna mossa fatta toccando la pagina');
if (!finita) errori.push('partita non finita');
const msg = await tel.textContent('#msg');
if (!/Vittoria/.test(msg || '')) errori.push('il telefono non mostra la vittoria: ' + msg);
// il gioco web: deve partire e mostrare il menu
const gioco = await br.newPage({ viewport: { width: 1280, height: 720 } });
gioco.on('pageerror', (e) => errori.push('gioco web: ' + e.message));
await gioco.goto(WEB + '/index.html');
await dormi(15000);
await gioco.screenshot({ path: FOTO + '/web_menu.png' });
await br.close();
console.log(errori.length ? 'ERRORI: ' + errori.join('; ') : 'TUTTO BENE');
process.exit(errori.length ? 1 : 0);
