// Firebase finto per le prove: stesso linguaggio REST del Realtime Database e dell'accesso anonimo,
// tutto in memoria. Se gli si passa il valutatore della ludoteca (valuta.mjs) e un file di regole,
// applica davvero le regole di sicurezza a ogni lettura e scrittura.
//   node strumenti/finto_firebase.mjs 9123 [percorso/valuta.mjs firebase/regole_arena.json]
import http from 'http';
import fs from 'fs';
const porta = +process.argv[2] || 9123;
let valuta = null, regole = null;
if (process.argv[3]) {
  valuta = await import(process.argv[3]);
  regole = { arena: JSON.parse(fs.readFileSync(process.argv[4], 'utf8')), '.read': false, '.write': false };
}
let albero = null, utenti = 0;
const negati = [];
const get = (t, p) => { for (const k of p) { if (t === null || typeof t !== 'object') return null; t = t[k] ?? null; } return t; };
const set = (t, p, v) => { if (!p.length) return v; const o = (t && typeof t === 'object') ? { ...t } : {}; const n = set(o[p[0]] ?? null, p.slice(1), v); if (n === null) delete o[p[0]]; else o[p[0]] = n; return Object.keys(o).length ? o : null; };
const norm = (v) => { if (v === null || v === undefined) return null; if (Array.isArray(v)) { const o = {}; v.forEach((x, i) => { const n = norm(x); if (n !== null) o[i] = n; }); return Object.keys(o).length ? o : null; } if (typeof v === 'object') { if (v['.sv'] === 'timestamp') return Date.now(); const o = {}; for (const k of Object.keys(v)) { const n = norm(v[k]); if (n !== null) o[k] = n; } return Object.keys(o).length ? o : null; } return v; };
http.createServer((rq, rs) => {
  if (process.env.LOG) console.log(rq.method, rq.url.split('?')[0]);
  let corpo = '';
  rq.on('data', (d) => corpo += d);
  rq.on('end', () => {
    const u = new URL(rq.url, 'http://x');
    const manda = (codice, dati) => { rs.writeHead(codice, { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Methods': '*', 'Access-Control-Allow-Headers': '*' }); rs.end(JSON.stringify(dati)); };
    if (rq.method === 'OPTIONS') return manda(200, {});
    if (u.pathname === '/_negati') return manda(200, negati);
    if (u.pathname === '/_albero') return manda(200, albero);
    if (u.pathname.startsWith('/aut/')) { const id = 'utente' + (++utenti); return manda(200, { localId: id, idToken: id, refreshToken: id }); }
    if (u.pathname.startsWith('/rin/')) { const id = JSON.parse(corpo).refresh_token; return manda(200, { user_id: id, id_token: id, refresh_token: id }); }
    const p = u.pathname.replace(/\.json$/, '').split('/').filter(Boolean);
    const uid = u.searchParams.get('auth') || null;
    let val = null;
    try { val = corpo ? JSON.parse(corpo) : null; } catch (e) { return manda(400, { error: 'json' }); }
    if (rq.method === 'GET') {
      if (valuta && !valuta.read(regole, albero, uid, p.join('/'))) { negati.push('GET ' + p.join('/') + ' ' + uid); return manda(401, { error: 'Permission denied' }); }
      // come il Firebase vero: un oggetto con chiavi 0..n-1 torna indietro come elenco
      const elenco = (v) => { if (v === null || typeof v !== 'object') return v; const k = Object.keys(v); const o = {}; for (const x of k) o[x] = elenco(v[x]); if (k.length && k.every((x, i) => String(i) === x)) return k.map((x) => o[x]); return o; };
      return manda(200, elenco(get(albero, p)));
    }
    let ops = [];
    if (rq.method === 'PUT') ops = [{ path: p.join('/'), value: val }];
    else if (rq.method === 'DELETE') ops = [{ path: p.join('/'), value: null }];
    else if (rq.method === 'PATCH') ops = Object.keys(val || {}).map((k) => ({ path: [...p, ...k.split('/')].join('/'), value: val[k] }));
    if (valuta) {
      const r = valuta.write(regole, albero, uid, ops, Date.now());
      if (!r.ok) { negati.push(rq.method + ' ' + p.join('/') + ' ' + uid + ': ' + r.perche); return manda(401, { error: 'Permission denied' }); }
    }
    for (const o of ops) albero = set(albero, o.path.split('/').filter(Boolean), norm(o.value));
    manda(200, val);
  });
}).listen(porta, '127.0.0.1', () => console.log('finto firebase in ascolto su', porta));
