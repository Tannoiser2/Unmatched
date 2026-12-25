/* Arena dei Duellanti: parti comuni alle pagine leggere (telefono e TV).
   JavaScript semplice e senza librerie, perché deve girare anche nei browser dei televisori. */
var Arena = (function () {
  var par = {};
  location.search.replace(/[?&]([^=&]+)=([^&]*)/g, function (_, k, v) { par[k] = decodeURIComponent(v); });
  var FB = par.fb || 'https://flammerouge-f8669-default-rtdb.europe-west1.firebasedatabase.app';
  var AUT = par.fb ? par.fb + '/aut' : 'https://identitytoolkit.googleapis.com/v1';
  var RIN = par.fb ? par.fb + '/rin' : 'https://securetoken.googleapis.com/v1';
  var CHIAVE = 'AIzaSyCf1NQodB-J3OrdU_gHYQ1I6VJtXBk1ciU';
  var RADICE = 'arena';
  var io = { uid: '', gettone: '', scade: 0 };
  var SQUADRE = ['#d9a23a', '#4f8fc8', '#c85a4f', '#5aa86a'];
  var TIPI = { attacco: '#a8322c', difesa: '#2f6396', versatile: '#6d4592', stratagemma: '#b08a2e' };
  var NOMI_TIPO = { attacco: 'Attacco', difesa: 'Difesa', versatile: 'Versatile', stratagemma: 'Stratagemma' };

  function chiama(metodo, url, corpo, fatto) {
    var x = new XMLHttpRequest();
    x.open(metodo, url, true);
    x.setRequestHeader('Content-Type', 'application/json');
    x.timeout = 12000;
    x.onreadystatechange = function () {
      if (x.readyState !== 4) return;
      var d = null;
      try { d = x.responseText ? JSON.parse(x.responseText) : null; } catch (e) { d = null; }
      fatto(x.status >= 200 && x.status < 300, d);
    };
    x.send(corpo === undefined || corpo === null ? null : JSON.stringify(corpo));
  }
  function memoria(k, v) {
    try { if (v === undefined) return localStorage.getItem(k); localStorage.setItem(k, v); } catch (e) { }
    return null;
  }
  function rinnova(fatto) {
    var r = memoria('arena_rinnovo');
    if (!r) return fatto(false);
    chiama('POST', RIN + '/token?key=' + CHIAVE, { grant_type: 'refresh_token', refresh_token: r }, function (ok, d) {
      if (!ok || !d) return fatto(false);
      io.uid = d.user_id; io.gettone = d.id_token; io.scade = Date.now() + 50 * 60000;
      memoria('arena_rinnovo', d.refresh_token);
      fatto(true);
    });
  }
  /* Accesso anonimo: il telefono conserva la sua identità, così può rientrare se cade la linea. */
  function accedi(fatto) {
    rinnova(function (ok) {
      if (ok) return fatto(true);
      chiama('POST', AUT + '/accounts:signUp?key=' + CHIAVE, { returnSecureToken: true }, function (ok2, d) {
        if (!ok2 || !d) return fatto(false);
        io.uid = d.localId; io.gettone = d.idToken; io.scade = Date.now() + 50 * 60000;
        memoria('arena_rinnovo', d.refreshToken);
        fatto(true);
      });
    });
  }
  function indirizzo(stanza, percorso) {
    return FB + '/' + RADICE + '/rooms/' + stanza + (percorso ? '/' + percorso : '') + '.json?auth=' + io.gettone;
  }
  function db(metodo, stanza, percorso, corpo, fatto) {
    function vai() { chiama(metodo, indirizzo(stanza, percorso), corpo, fatto || function () { }); }
    if (Date.now() > io.scade) rinnova(vai); else vai();
  }

  /* ── codice QR: byte, correzione L, versioni 1-6, maschera 0 ── */
  function qr(testo) {
    var DATI = [0, 19, 34, 55, 80, 108, 136], ECC = [0, 7, 10, 15, 20, 26, 18], BL = [0, 1, 1, 1, 1, 1, 2];
    var by = [], i, j, s = unescape(encodeURIComponent(testo));
    for (i = 0; i < s.length; i++) by.push(s.charCodeAt(i));
    var v = 0;
    for (i = 1; i <= 6; i++) if (by.length <= DATI[i] - 2) { v = i; break; }
    if (!v) return [];
    function mul(x, y) { var z = 0; for (var k = 7; k >= 0; k--) { z = ((z << 1) ^ ((z >>> 7) * 0x11D)) & 0xFFFF; z ^= ((y >>> k) & 1) * x; } return z & 255; }
    var n = 17 + 4 * v, bit = [0, 1, 0, 0];
    for (i = 7; i >= 0; i--) bit.push((by.length >> i) & 1);
    for (j = 0; j < by.length; j++) for (i = 7; i >= 0; i--) bit.push((by[j] >> i) & 1);
    var cap = DATI[v] * 8;
    for (i = 0; i < 4 && bit.length < cap; i++) bit.push(0);
    while (bit.length % 8) bit.push(0);
    var par2 = [];
    for (i = 0; i < bit.length; i += 8) { var x = 0; for (j = 0; j < 8; j++) x = (x << 1) | bit[i + j]; par2.push(x); }
    var pad = 0xEC;
    while (par2.length < DATI[v]) { par2.push(pad); pad = pad === 0xEC ? 0x11 : 0xEC; }
    var g = ECC[v], div = [], radice = 1;
    for (i = 0; i < g; i++) div.push(0);
    div[g - 1] = 1;
    for (i = 0; i < g; i++) { for (j = 0; j < g; j++) { div[j] = mul(div[j], radice); if (j + 1 < g) div[j] ^= div[j + 1]; } radice = mul(radice, 2); }
    var nb = BL[v], pb = DATI[v] / nb, blocchi = [], ecc = [], b;
    for (b = 0; b < nb; b++) {
      var d = par2.slice(b * pb, (b + 1) * pb), r = [];
      for (i = 0; i < g; i++) r.push(0);
      for (i = 0; i < d.length; i++) { var f = d[i] ^ r.shift(); r.push(0); for (j = 0; j < g; j++) r[j] ^= mul(div[j], f); }
      blocchi.push(d); ecc.push(r);
    }
    var tutto = [];
    for (i = 0; i < pb; i++) for (b = 0; b < nb; b++) tutto.push(blocchi[b][i]);
    for (i = 0; i < g; i++) for (b = 0; b < nb; b++) tutto.push(ecc[b][i]);
    var m = [], fz = [], y, xx;
    for (y = 0; y < n; y++) { m.push([]); fz.push([]); for (xx = 0; xx < n; xx++) { m[y].push(false); fz[y].push(false); } }
    function metti(x, y, scuro) { if (x >= 0 && x < n && y >= 0 && y < n) { m[y][x] = scuro; fz[y][x] = true; } }
    for (i = 0; i < n; i++) { metti(6, i, i % 2 === 0); metti(i, 6, i % 2 === 0); }
    var cc = [[3, 3], [n - 4, 3], [3, n - 4]], dx, dy, dd;
    for (i = 0; i < 3; i++) for (dy = -4; dy <= 4; dy++) for (dx = -4; dx <= 4; dx++) { dd = Math.max(Math.abs(dx), Math.abs(dy)); metti(cc[i][0] + dx, cc[i][1] + dy, dd !== 2 && dd !== 4); }
    if (v >= 2) for (dy = -2; dy <= 2; dy++) for (dx = -2; dx <= 2; dx++) metti(n - 7 + dx, n - 7 + dy, Math.max(Math.abs(dx), Math.abs(dy)) !== 1);
    var fmt = 0x77C4;
    for (i = 0; i < 6; i++) metti(8, i, ((fmt >> i) & 1) === 1);
    metti(8, 7, ((fmt >> 6) & 1) === 1); metti(8, 8, ((fmt >> 7) & 1) === 1); metti(7, 8, ((fmt >> 8) & 1) === 1);
    for (i = 9; i < 15; i++) metti(14 - i, 8, ((fmt >> i) & 1) === 1);
    for (i = 0; i < 8; i++) metti(n - 1 - i, 8, ((fmt >> i) & 1) === 1);
    for (i = 8; i < 15; i++) metti(8, n - 15 + i, ((fmt >> i) & 1) === 1);
    metti(8, n - 8, true);
    var k = 0, destra = n - 1, vert;
    while (destra >= 1) {
      if (destra === 6) destra = 5;
      for (vert = 0; vert < n; vert++) for (j = 0; j < 2; j++) {
        var px = destra - j, su = ((destra + 1) & 2) === 0, py = su ? n - 1 - vert : vert;
        if (!fz[py][px] && k < tutto.length * 8) { m[py][px] = ((tutto[k >> 3] >> (7 - (k & 7))) & 1) === 1; k++; }
      }
      destra -= 2;
    }
    for (y = 0; y < n; y++) for (xx = 0; xx < n; xx++) if (!fz[y][xx] && (xx + y) % 2 === 0) m[y][xx] = !m[y][xx];
    return m;
  }
  function disegnaQR(ctx, testo, x, y, lato) {
    var m = qr(testo);
    ctx.fillStyle = '#fff'; ctx.fillRect(x, y, lato, lato);
    if (!m.length) return;
    var n = m.length, q = Math.floor(lato / (n + 4)), ox = x + (lato - n * q) / 2, oy = y + (lato - n * q) / 2;
    ctx.fillStyle = '#000';
    for (var r = 0; r < n; r++) for (var c = 0; c < n; c++) if (m[r][c]) ctx.fillRect(ox + c * q, oy + r * q, q, q);
  }

  /* ── disegno dell'arena su Canvas 2D ── */
  function viva(p) { return p.pv > 0 && p.nodo !== ''; }
  function testoCentrato(ctx, t, x, y, px, colore, font) {
    ctx.font = (font || 'bold') + ' ' + Math.round(px) + 'px Georgia, serif';
    ctx.textAlign = 'center'; ctx.textBaseline = 'middle'; ctx.fillStyle = colore; ctx.fillText(t, x, y);
  }
  /* Disegna la mappa nel rettangolo dato. `luce` = {nodi:{}, pedine:{}, sel:pid, pos:{pid:[x,y]}, pv:{pid:n}, tempo}.
     Restituisce le zone toccabili: [{tipo:'pedina'|'nodo', id, x, y, r}]. */
  function disegnaMappa(ctx, R, cat, s, luce) {
    luce = luce || {};
    var mp = cat.mappa, sc = Math.min(R.w / 1000, R.h / 620), ox = R.x + (R.w - 1000 * sc) / 2, oy = R.y + (R.h - 620 * sc) / 2;
    function P(n) { var d = mp.nodi[n]; return [ox + d.x * sc, oy + d.y * sc]; }
    var r = 34 * sc, n, i, toccabili = [], t = luce.tempo || 0, pulsa = 0.5 + 0.5 * Math.sin(t * 5);
    var gr = ctx.createLinearGradient(0, R.y, 0, R.y + R.h);
    var temi = { fucina: ['#2b1c14', '#120c0a'], ponte: ['#1d2a33', '#0e1519'], giardino: ['#18301f', '#0c1710'] };
    var tm = temi[mp.tema] || temi.fucina;
    gr.addColorStop(0, tm[0]); gr.addColorStop(1, tm[1]);
    ctx.fillStyle = gr; ctx.fillRect(R.x, R.y, R.w, R.h);
    for (n in mp.nodi) {
      var zs = mp.nodi[n].zone, c = P(n);
      for (i = 0; i < zs.length; i++) {
        ctx.globalAlpha = 0.16; ctx.fillStyle = (mp.zone[zs[i]] || {}).colore || '#888';
        ctx.beginPath(); ctx.arc(c[0], c[1], r * (2.1 - i * 0.25), 0, 6.2832); ctx.fill();
      }
    }
    ctx.globalAlpha = 1;
    for (n in mp.nodi) {
      var vic = mp.nodi[n].vicini;
      for (i = 0; i < vic.length; i++) if (n < vic[i]) {
        var a = P(n), b = P(vic[i]);
        ctx.strokeStyle = 'rgba(0,0,0,.5)'; ctx.lineWidth = 7 * sc; ctx.setLineDash([]);
        ctx.beginPath(); ctx.moveTo(a[0], a[1]); ctx.lineTo(b[0], b[1]); ctx.stroke();
        ctx.strokeStyle = 'rgba(217,179,92,.6)'; ctx.lineWidth = 3 * sc; ctx.setLineDash([10 * sc, 10 * sc]);
        ctx.beginPath(); ctx.moveTo(a[0], a[1]); ctx.lineTo(b[0], b[1]); ctx.stroke();
      }
    }
    ctx.setLineDash([]);
    for (n in mp.nodi) {
      var z2 = mp.nodi[n].zone, c2 = P(n);
      for (i = 0; i < z2.length; i++) {
        ctx.strokeStyle = (mp.zone[z2[i]] || {}).colore || '#888'; ctx.lineWidth = r * 0.2;
        ctx.beginPath(); ctx.arc(c2[0], c2[1], r * 0.92, -1.5708 + 6.2832 * i / z2.length, -1.5708 + 6.2832 * (i + 1) / z2.length); ctx.stroke();
      }
      ctx.fillStyle = '#3b342c'; ctx.beginPath(); ctx.arc(c2[0], c2[1], r * 0.8, 0, 6.2832); ctx.fill();
      if (luce.nodi && luce.nodi[n]) {
        ctx.fillStyle = 'rgba(217,179,92,' + (0.35 + 0.3 * pulsa) + ')'; ctx.beginPath(); ctx.arc(c2[0], c2[1], r * 0.8, 0, 6.2832); ctx.fill();
        ctx.strokeStyle = '#fff2b3'; ctx.lineWidth = 3 * sc; ctx.beginPath(); ctx.arc(c2[0], c2[1], r * 1.1, 0, 6.2832); ctx.stroke();
        toccabili.push({ tipo: 'nodo', id: n, x: c2[0], y: c2[1], r: r * 1.4 });
      }
    }
    for (i = 0; i < s.pedine.length; i++) {
      var p = s.pedine[i];
      var pos = luce.pos && luce.pos[p.id] ? [ox + luce.pos[p.id][0] * sc, oy + luce.pos[p.id][1] * sc] : (viva(p) ? P(p.nodo) : null);
      if (!pos || (!viva(p) && !(luce.pos && luce.pos[p.id]))) continue;
      var g = s.giocatori[p.g], def = cat.combattenti[g.comb] || {}, eroe = p.tipo === 'eroe', rr = r * (eroe ? 0.92 : 0.66), sq = SQUADRE[g.squadra % 4];
      if ((luce.pedine && luce.pedine[p.id]) || luce.sel === p.id) {
        ctx.strokeStyle = luce.sel === p.id ? '#fff' : '#fff2b3'; ctx.lineWidth = 4 * sc;
        ctx.beginPath(); ctx.arc(pos[0], pos[1], rr * (1.3 + 0.08 * pulsa), 0, 6.2832); ctx.stroke();
      }
      ctx.fillStyle = sq; ctx.beginPath(); ctx.arc(pos[0], pos[1], rr, 0, 6.2832); ctx.fill();
      ctx.fillStyle = def.colore || '#555'; ctx.beginPath(); ctx.arc(pos[0], pos[1], rr * 0.84, 0, 6.2832); ctx.fill();
      testoCentrato(ctx, p.nome.replace(/^(Il |La |Dama |Dottor |Capitana )/, '').charAt(0), pos[0], pos[1], rr * 0.95, '#f4ead2');
      var pv = luce.pv && luce.pv[p.id] !== undefined ? luce.pv[p.id] : p.pv, quota = Math.max(0, pv / p.pvmax);
      ctx.strokeStyle = 'rgba(0,0,0,.6)'; ctx.lineWidth = rr * 0.16; ctx.beginPath(); ctx.arc(pos[0], pos[1], rr * 1.13, 0, 6.2832); ctx.stroke();
      ctx.strokeStyle = quota > 0.5 ? '#4f8f5a' : (quota > 0.25 ? '#c8a23a' : '#b3372f');
      ctx.beginPath(); ctx.arc(pos[0], pos[1], rr * 1.13, -1.5708, -1.5708 + 6.2832 * quota); ctx.stroke();
      ctx.fillStyle = '#141018'; ctx.beginPath(); ctx.arc(pos[0] + rr * 0.82, pos[1] + rr * 0.82, rr * 0.44, 0, 6.2832); ctx.fill();
      testoCentrato(ctx, String(pv), pos[0] + rr * 0.82, pos[1] + rr * 0.84, rr * 0.6, '#efe2c4');
      var st = 0, colori = { guardia: '#3f78a8', furia: '#b3372f', vulnerabile: '#7a4f9a', immobile: '#888' };
      for (var nome in p.stati) { ctx.fillStyle = colori[nome] || '#d9b35c'; ctx.beginPath(); ctx.arc(pos[0] - rr * 0.9 + st * rr * 0.5, pos[1] - rr * 1.05, rr * 0.18, 0, 6.2832); ctx.fill(); st++; }
      toccabili.push({ tipo: 'pedina', id: p.id, x: pos[0], y: pos[1], r: rr * 1.4 });
    }
    return toccabili;
  }
  function spezza(ctx, testo, larg) {
    var parole = String(testo).split(' '), righe = [], riga = '';
    for (var i = 0; i < parole.length; i++) {
      var prova = riga ? riga + ' ' + parole[i] : parole[i];
      if (ctx.measureText(prova).width > larg && riga) { righe.push(riga); riga = parole[i]; } else riga = prova;
    }
    if (riga) righe.push(riga);
    return righe;
  }
  function disegnaCarta(ctx, x, y, w, h, d, coperta) {
    ctx.fillStyle = 'rgba(0,0,0,.4)'; ctx.fillRect(x + 3, y + 5, w, h);
    if (coperta || !d) {
      ctx.fillStyle = '#261c2e'; ctx.fillRect(x, y, w, h);
      ctx.fillStyle = '#3a2a44'; ctx.fillRect(x + w * 0.05, y + w * 0.05, w * 0.9, h - w * 0.1);
      ctx.strokeStyle = '#8a6a2a'; ctx.lineWidth = 2; ctx.strokeRect(x + w * 0.05, y + w * 0.05, w * 0.9, h - w * 0.1);
      return;
    }
    var col = TIPI[d.tipo] || '#8a6a2a';
    ctx.fillStyle = '#2a1512'; ctx.fillRect(x, y, w, h);
    ctx.fillStyle = '#efe2c4'; ctx.fillRect(x + w * 0.035, y + w * 0.035, w * 0.93, h - w * 0.07);
    ctx.fillStyle = col; ctx.fillRect(x + w * 0.035, y + w * 0.035, w * 0.93, h * 0.27);
    ctx.fillStyle = '#d9b35c'; ctx.fillRect(x + w * 0.035, y + w * 0.035 + h * 0.27, w * 0.93, h * 0.012);
    if (d.tipo !== 'stratagemma') {
      ctx.fillStyle = '#141018'; ctx.beginPath(); ctx.arc(x + w * 0.2, y + h * 0.15, w * 0.135, 0, 6.2832); ctx.fill();
      ctx.fillStyle = '#efe2c4'; ctx.beginPath(); ctx.arc(x + w * 0.2, y + h * 0.15, w * 0.115, 0, 6.2832); ctx.fill();
      testoCentrato(ctx, String(d.val), x + w * 0.2, y + h * 0.155, w * 0.19, '#3a1512');
    }
    testoCentrato(ctx, NOMI_TIPO[d.tipo] || '', x + w * 0.62, y + h * 0.15, w * 0.075, 'rgba(255,255,255,.75)', 'italic');
    ctx.font = 'bold ' + Math.round(w * 0.082) + 'px Georgia, serif'; ctx.textAlign = 'center'; ctx.textBaseline = 'alphabetic'; ctx.fillStyle = '#141018';
    var rn = spezza(ctx, d.nome, w * 0.86), yy = y + h * 0.3 + w * 0.115, i;
    for (i = 0; i < rn.length && i < 2; i++) { ctx.fillText(rn[i], x + w / 2, yy); yy += w * 0.095; }
    var chi = d.chi === 'eroe' ? 'solo eroe' : (d.chi === 'gregario' ? 'solo gregari' : '');
    if (chi) { ctx.font = 'italic ' + Math.round(w * 0.062) + 'px Georgia, serif'; ctx.fillStyle = col; ctx.fillText(chi, x + w / 2, yy); yy += w * 0.075; }
    ctx.font = Math.round(w * 0.066) + 'px Georgia, serif'; ctx.textAlign = 'left'; ctx.fillStyle = '#141018';
    var rt = spezza(ctx, d.testo || '', w * 0.84);
    yy += w * 0.03;
    for (i = 0; i < rt.length && i < 9; i++) { ctx.fillText(rt[i], x + w * 0.08, yy); yy += w * 0.082; }
    if (d.slancio > 0) {
      ctx.fillStyle = '#141018'; ctx.beginPath(); ctx.arc(x + w * 0.84, y + h * 0.915, w * 0.085, 0, 6.2832); ctx.fill();
      testoCentrato(ctx, String(d.slancio), x + w * 0.84, y + h * 0.92, w * 0.1, '#d9b35c');
    }
  }
  return { par: par, io: io, accedi: accedi, db: db, memoria: memoria, qr: qr, disegnaQR: disegnaQR, disegnaMappa: disegnaMappa,
    disegnaCarta: disegnaCarta, testoCentrato: testoCentrato, spezza: spezza, viva: viva, SQUADRE: SQUADRE, TIPI: TIPI };
})();
