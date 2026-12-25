class_name CodiceQR
extends RefCounted
## Generatore di codici QR (modalità byte, correzione L, versioni 1-6, maschera 0).
## Basta per un indirizzo fino a 134 caratteri: quello della stanza ne usa una sessantina.

const DATI := [0, 19, 34, 55, 80, 108, 136]
const CORREZIONE := [0, 7, 10, 15, 20, 26, 18]
const BLOCCHI := [0, 1, 1, 1, 1, 1, 2]


static func _mul(x: int, y: int) -> int:
	var z = 0
	for i in range(7, -1, -1):
		z = ((z << 1) ^ ((z >> 7) * 0x11D)) & 0xFFFF
		z ^= ((y >> i) & 1) * x
	return z & 0xFF


static func _divisore(grado: int) -> Array:
	var r = []
	r.resize(grado)
	r.fill(0)
	r[grado - 1] = 1
	var radice = 1
	for _i in grado:
		for j in grado:
			r[j] = _mul(r[j], radice)
			if j + 1 < grado:
				r[j] ^= r[j + 1]
		radice = _mul(radice, 2)
	return r


static func _resto(dati: Array, div: Array) -> Array:
	var r = []
	r.resize(div.size())
	r.fill(0)
	for b in dati:
		var f = b ^ r.pop_front()
		r.append(0)
		for i in r.size():
			r[i] ^= _mul(div[i], f)
	return r


## Restituisce la matrice (Array di righe di bool, true = scuro) oppure [] se il testo è troppo lungo.
static func matrice(testo: String) -> Array:
	var bytes = testo.to_utf8_buffer()
	var v = 0
	for k in range(1, 7):
		if bytes.size() <= DATI[k] - 2:
			v = k
			break
	if v == 0:
		return []
	var n = 17 + 4 * v
	# flusso di bit: modalità byte, lunghezza, dati, terminatore, riempimento
	var bit = [0, 1, 0, 0]
	for i in range(7, -1, -1):
		bit.append((bytes.size() >> i) & 1)
	for b in bytes:
		for i in range(7, -1, -1):
			bit.append((b >> i) & 1)
	var cap = DATI[v] * 8
	for _i in min(4, cap - bit.size()):
		bit.append(0)
	while bit.size() % 8 != 0:
		bit.append(0)
	var parole = []
	for i in range(0, bit.size(), 8):
		var x = 0
		for j in 8:
			x = (x << 1) | bit[i + j]
		parole.append(x)
	var pad = 0xEC
	while parole.size() < DATI[v]:
		parole.append(pad)
		pad = 0x11 if pad == 0xEC else 0xEC
	# correzione d'errore e intreccio dei blocchi
	var nb = BLOCCHI[v]
	var per_blocco = DATI[v] / nb
	var div = _divisore(CORREZIONE[v])
	var blocchi = []
	var ecc = []
	for b in nb:
		var d = parole.slice(b * per_blocco, (b + 1) * per_blocco)
		blocchi.append(d)
		ecc.append(_resto(d, div))
	var tutto = []
	for i in per_blocco:
		for b in nb:
			tutto.append(blocchi[b][i])
	for i in CORREZIONE[v]:
		for b in nb:
			tutto.append(ecc[b][i])
	# matrice e zone riservate
	var m = []
	var f = []
	for y in n:
		var r1 = []
		var r2 = []
		r1.resize(n)
		r1.fill(false)
		r2.resize(n)
		r2.fill(false)
		m.append(r1)
		f.append(r2)
	var metti = func(x, y, scuro):
		if x >= 0 and x < n and y >= 0 and y < n:
			m[y][x] = scuro
			f[y][x] = true
	for i in n:
		metti.call(6, i, i % 2 == 0)
		metti.call(i, 6, i % 2 == 0)
	for c in [[3, 3], [n - 4, 3], [3, n - 4]]:
		for dy in range(-4, 5):
			for dx in range(-4, 5):
				var d = max(abs(dx), abs(dy))
				metti.call(c[0] + dx, c[1] + dy, d != 2 and d != 4)
	if v >= 2:
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				metti.call(n - 7 + dx, n - 7 + dy, max(abs(dx), abs(dy)) != 1)
	# informazioni di formato (livello L, maschera 0)
	var fmt = 0x77C4
	for i in 6:
		metti.call(8, i, ((fmt >> i) & 1) == 1)
	metti.call(8, 7, ((fmt >> 6) & 1) == 1)
	metti.call(8, 8, ((fmt >> 7) & 1) == 1)
	metti.call(7, 8, ((fmt >> 8) & 1) == 1)
	for i in range(9, 15):
		metti.call(14 - i, 8, ((fmt >> i) & 1) == 1)
	for i in 8:
		metti.call(n - 1 - i, 8, ((fmt >> i) & 1) == 1)
	for i in range(8, 15):
		metti.call(8, n - 15 + i, ((fmt >> i) & 1) == 1)
	metti.call(8, n - 8, true)
	# dati a zig-zag dal basso a destra
	var k = 0
	var destra = n - 1
	while destra >= 1:
		if destra == 6:
			destra = 5
		for vert in n:
			for j in 2:
				var x = destra - j
				var su = ((destra + 1) & 2) == 0
				var y = n - 1 - vert if su else vert
				if not f[y][x] and k < tutto.size() * 8:
					m[y][x] = ((tutto[k >> 3] >> (7 - (k & 7))) & 1) == 1
					k += 1
		destra -= 2
	for y in n:
		for x in n:
			if not f[y][x] and (x + y) % 2 == 0:
				m[y][x] = not m[y][x]
	return m


## Disegna il codice su un CanvasItem, con il bordo bianco che serve ai lettori.
static func disegna(c: CanvasItem, testo: String, rett: Rect2) -> void:
	var m = matrice(testo)
	c.draw_rect(rett, Color.WHITE)
	if m.is_empty():
		return
	var n = m.size()
	var lato = floor(min(rett.size.x, rett.size.y) / (n + 4))
	var o = rett.position + (rett.size - Vector2(n, n) * lato) / 2.0
	for y in n:
		for x in n:
			if m[y][x]:
				c.draw_rect(Rect2(o + Vector2(x, y) * lato, Vector2(lato, lato)), Color.BLACK)
