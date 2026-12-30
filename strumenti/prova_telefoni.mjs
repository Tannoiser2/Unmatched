// Prova completa del gioco in rete: due telefoni finti entrano nella stanza aperta dal gioco,
// scelgono posto e combattente e giocano fino alla fine mandando solo mosse permesse.
// In mezzo provano anche a barare: mosse fuori turno, mosse a nome dell'altro, letture proibite.
//   node strumenti/prova_telefoni.mjs http://127.0.0.1:9123
const FB = process.argv[2] || 'http://127.0.0.1:9123';
const j = async (m, u, b) => { const r = await fetch(u, { method: m, headers: { 'Content-Type': 'application/json' }, body: b === undefined ? undefined : JSON.stringify(b) }); let d = null; try { d = await r.json(); } catch (e) { } return { ok: r.ok, d }; };
const dormi = (ms) => new Promise((r) => setTimeout(r, ms));
let stanza = '';
for (let i = 0; i < 120 && !stanza; i++) { const a = (await j('GET', FB + '/_albero')).d; const k = a && a.arena && a.arena.rooms ? Object.keys(a.arena.rooms) : []; if (k.length && a.arena.rooms[k[0]].cfg) stanza = k[0]; else await dormi(500); }
if (!stanza) { console.log('ERRORE: nessuna stanza aperta'); process.exit(1); }
console.log('stanza', stanza);
const R = (uid, p) => `${FB}/arena/rooms/${stanza}${p ? '/' + p : ''}.json?auth=${uid}`;
const esiti = { mosse: [0, 0], rifiutate_giuste: 0, errori: [] };
const tel = [];
const ospite = (await j('GET', `${FB}/arena/rooms/${stanza}/host.json?auth=x`)).d;
for (let i = 0; i < 2; i++) { let u = (await j('POST', FB + '/aut/accounts:signUp', {})).d.localId; while (u === ospite) u = (await j('POST', FB + '/aut/accounts:signUp', {})).d.localId; tel.push({ uid: u, posto: i, comb: ['unmatchedt_spider_man', 'unmatchedt_golden_bat'][i] }); }
for (const t of tel) { const r = await j('PUT', R(t.uid, 'seats/' + t.posto), { uid: t.uid, name: 'Telefono ' + (t.posto + 1), comb: t.comb, t: { '.sv': 'timestamp' } }); if (!r.ok) esiti.errori.push('posto negato'); }
// tentativi di barare in sala
if ((await j('PUT', R(tel[1].uid, 'seats/0'), { uid: tel[1].uid, name: 'ladro' })).ok) esiti.errori.push('ha rubato il posto 0'); else esiti.rifiutate_giuste++;
if ((await j('PUT', R(tel[1].uid, 'status'), 'fine')).ok) esiti.errori.push('un telefono ha cambiato lo stato della stanza'); else esiti.rifiutate_giuste++;
let finita = false, giri = 0, barato = false;
const batti = setInterval(() => tel.forEach((t) => j('PATCH', R(t.uid, 'seats/' + t.posto), { t: { '.sv': 'timestamp' } })), 4000);
while (!finita && giri < 4000) {
  giri++;
  for (const t of tel) {
    const r = await j('GET', R(t.uid, 'labels/' + t.uid));
    if (!r.ok || !r.d) continue;
    const s = JSON.parse(r.d);
    if (s.vincitore >= 0) { finita = true; break; }
    // la vista privata non deve contenere la mano dell'altro
    const altro = s.giocatori[1 - t.posto];
    if (altro.mano.length) esiti.errori.push('nella vista privata c\'è la mano avversaria');
    if (!s.attesa || s.attesa.g !== t.posto || !s.attesa.opz || t.visto === s.seq) {
      if (!barato && s.attesa && s.attesa.g !== t.posto && s.seq > 6) {
        barato = true;
        // fuori turno: la mossa viene scritta (il posto è suo) ma l'arbitro la deve ignorare
        await j('PUT', R(t.uid, 'acts/' + Date.now() + '111'), { s: t.posto, k: 'm', v: s.seq + ':0' });
        // a nome dell'altro: devono fermarla le regole
        if ((await j('PUT', R(t.uid, 'acts/' + Date.now() + '222'), { s: 1 - t.posto, k: 'm', v: s.seq + ':0' })).ok) esiti.errori.push('mossa a nome dell\'altro accettata'); else esiti.rifiutate_giuste++;
        if ((await j('GET', R(t.uid, 'labels/' + tel[1 - t.posto].uid))).ok) esiti.errori.push('letta la mano dell\'altro'); else esiti.rifiutate_giuste++;
        { const rr = await j('GET', R(t.uid, 'acts')); if (rr.ok) { const ho = (await j('GET', R(t.uid, 'host'))).d; esiti.errori.push('lette le mosse altrui (uid ' + t.uid + ', host ' + ho + ')'); } else esiti.rifiutate_giuste++; }
        if ((await j('PUT', R(t.uid, 'game/s'), '{}')).ok) esiti.errori.push('un telefono ha riscritto lo stato'); else esiti.rifiutate_giuste++;
      }
      continue;
    }
    t.visto = s.seq;
    const opz = s.attesa.opz;
    let i = opz.findIndex((o) => o.t === 'attacco');
    if (i < 0 || Math.random() < 0.3) i = Math.floor(Math.random() * opz.length);
    if (s.attesa.tipo === 'mov' && Math.random() < 0.5) i = 0;
    await j('PUT', R(t.uid, 'acts/' + Date.now() + String(100 + Math.floor(Math.random() * 900))), { s: t.posto, k: 'm', v: s.seq + ':' + i });
    esiti.mosse[t.posto]++;
  }
  await dormi(150);
}
clearInterval(batti);
const pub = await j('GET', R(tel[0].uid, 'game/s'));
if (pub.ok && pub.d) { const s = JSON.parse(pub.d); for (const g of s.giocatori) if (g.mano.length || g.mazzo.length) esiti.errori.push('lo stato pubblico contiene carte nascoste'); if (s.pila || s.rng !== undefined) esiti.errori.push('lo stato pubblico contiene dati interni'); console.log('vincitore squadra', s.vincitore, 'turni', s.turno.n); }
const st = await j('GET', R(tel[0].uid, 'status'));
console.log('stato stanza:', st.d, '| mosse inviate:', esiti.mosse, '| tentativi di barare respinti:', esiti.rifiutate_giuste);
console.log('negati dal database:', (await j('GET', FB + '/_negati')).d.length);
if (!finita) esiti.errori.push('la partita non è finita');
console.log(esiti.errori.length ? 'ERRORI: ' + esiti.errori.join('; ') : 'TUTTO BENE');
process.exit(esiti.errori.length ? 1 : 0);
