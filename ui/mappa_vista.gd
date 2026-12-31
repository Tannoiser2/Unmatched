class_name MappaVista
extends Control
## Il tavolo: arena a nodi e zone, pedine, evidenziazioni ed effetti.
## Si sposta trascinando (un dito o il mouse), si ingrandisce con la rotella o pizzicando con due dita.
## Le pedine restano ferme sul tavolo col loro orientamento.

signal nodo_scelto(nodo)
signal pedina_scelta(pid)

var m: Motore
var s: Dictionary = {}
var mostra_nodo := {}      # pid -> posizione in coordinate mappa (animata)
var mostra_pv := {}        # pid -> punti vita mostrati
var nascoste := {}         # pid -> true se sconfitta e già animata
var nodi_attivi := {}      # nodo -> true
var pedine_attive := {}    # pid -> true
var pedina_sel := -1
var lampi := []            # effetti temporanei: {pos, t, durata, colore, testo}
var scossa := {}           # pid -> intensità
var zoom := 1.0
var spostamento := Vector2.ZERO
var _tocchi := {}
var _premuto := false
var _trascinato := 0.0
var _pizzico_dist := 0.0
var _pizzico_centro := Vector2.ZERO
var _tempo := 0.0
var interattiva := true
var solo_tabellone := false   # usata dalla vista 3D: disegna il tabellone senza pedine
var v3d: Vista3D = null


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func imposta(motore: Motore, stato: Dictionary) -> void:
	m = motore
	s = stato
	for p in s["pedine"]:
		var id = int(p["id"])
		mostra_pv[id] = int(p["pv"])
		if p["nodo"] != "":
			mostra_nodo[id] = _pos_nodo(p["nodo"])
		elif int(p["pv"]) <= 0:
			nascoste[id] = true
	queue_redraw()


func sincronizza() -> void:
	for p in s["pedine"]:
		var id = int(p["id"])
		mostra_pv[id] = int(p["pv"])
		if m.viva(p):
			mostra_nodo[id] = _pos_nodo(p["nodo"])
			nascoste.erase(id)
		else:
			nascoste[id] = true
	queue_redraw()


func _pos_nodo(n: String) -> Vector2:
	var d = m.mappa(s)["nodi"][n]
	return Vector2(float(d["x"]), float(d["y"]))


# ── dalla mappa (1000 x 620) allo schermo ──
func _scala() -> float:
	return min(size.x / 1000.0, size.y / 620.0) * zoom


func a_schermo(p: Vector2) -> Vector2:
	return size / 2.0 + (p - Vector2(500, 310)) * _scala() + spostamento


func _limita() -> void:
	zoom = clamp(zoom, 0.8, 3.0)
	var lim = Vector2(500, 310) * _scala()
	spostamento.x = clamp(spostamento.x, -lim.x, lim.x)
	spostamento.y = clamp(spostamento.y, -lim.y, lim.y)


func _process(dt: float) -> void:
	_tempo += dt
	var vivo = not nodi_attivi.is_empty() or not pedine_attive.is_empty() or not lampi.is_empty() or not scossa.is_empty()
	for l in lampi:
		l["t"] += dt
	lampi = lampi.filter(func(l): return l["t"] < l["durata"])
	for k in scossa.keys():
		scossa[k] -= dt * 2.5
		if scossa[k] <= 0:
			scossa.erase(k)
	if vivo:
		queue_redraw()


func lampo(pid: int, testo: String, colore: Color, durata: float = 1.1) -> void:
	if mostra_nodo.has(pid):
		lampi.append({"pos": mostra_nodo[pid], "t": 0.0, "durata": durata, "colore": colore, "testo": testo})


func in_3d() -> bool:
	return v3d != null


func alterna_3d() -> void:
	if v3d != null:
		v3d.queue_free()
		v3d = null
	else:
		v3d = Vista3D.new()
		add_child(v3d)
		v3d.costruisci(self)
	queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	if v3d != null:
		v3d.entrata(ev)
		return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_tocchi[ev.index] = ev.position
		else:
			_tocchi.erase(ev.index)
		# cambiando il numero di dita si riparte da capo: niente salti quando si staccano
		_pizzico_dist = 0.0
		_pizzico_centro = Vector2.ZERO
		_trascinato = 99.0 if _tocchi.size() >= 1 and not ev.pressed else _trascinato
		return
	if ev is InputEventScreenDrag:
		_tocchi[ev.index] = ev.position
		if _tocchi.size() >= 2:
			var k = _tocchi.keys()
			var a: Vector2 = _tocchi[k[0]]
			var b: Vector2 = _tocchi[k[1]]
			var d = a.distance_to(b)
			var c = (a + b) / 2.0
			if _pizzico_dist > 0.0 and d > 0.0:
				# due dita: zoom sul punto medio e spostamento insieme alle dita
				spostamento += c - _pizzico_centro
				_zoom_su(c, d / _pizzico_dist)
			_pizzico_dist = d
			_pizzico_centro = c
			_trascinato = 99.0
		return
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			_zoom_su(ev.position, 1.12)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			_zoom_su(ev.position, 1.0 / 1.12)
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_premuto = true
				_trascinato = 0.0
			else:
				if _premuto and _trascinato < 10.0 and _tocchi.size() < 2:
					_clic(ev.position)
				_premuto = false
	elif ev is InputEventMouseMotion and _premuto and _tocchi.size() < 2:
		_trascinato += ev.relative.length()
		if _trascinato >= 10.0:
			spostamento += ev.relative
			_limita()
			queue_redraw()


func _zoom_su(punto: Vector2, fattore: float) -> void:
	var prima = zoom
	zoom = clamp(zoom * fattore, 0.8, 3.0)
	var f = zoom / prima
	spostamento = (spostamento - (punto - size / 2.0)) * f + (punto - size / 2.0)
	_limita()
	queue_redraw()


## Segnalini sul tabellone: disegnati a codice, uno stile per tipo.
func _segnalini() -> void:
	if s.is_empty() or not s.has("segn"):
		return
	var r = _raggio()
	for tipo in s["segn"]:
		for n in s["segn"][tipo]:
			if not m.mappa(s)["nodi"].has(n):
				continue
			var c = a_schermo(_pos_nodo(n)) + Vector2(r * 0.55, -r * 0.55)
			var q = r * 0.42
			match str(tipo):
				"ombra":
					draw_circle(c, q, Color(0.12, 0.05, 0.2, 0.92))
					draw_arc(c, q, 0, TAU, 20, Color(0.6, 0.35, 0.85), 2.0)
				"nebbia":
					draw_circle(c, q * 1.15, Color(0.85, 0.9, 0.95, 0.55))
					draw_arc(c, q * 1.15, 0, TAU, 20, Color(1, 1, 1, 0.9), 2.0)
				"intuizione":
					draw_colored_polygon(PackedVector2Array([c + Vector2(0, -q), c + Vector2(q, 0), c + Vector2(0, q), c + Vector2(-q, 0)]), Color(0.95, 0.78, 0.25))
					draw_polyline(PackedVector2Array([c + Vector2(0, -q), c + Vector2(q, 0), c + Vector2(0, q), c + Vector2(-q, 0), c + Vector2(0, -q)]), Color(0.4, 0.25, 0.05), 2.0)
				"sciagura":
					draw_circle(c, q, Color(0.55, 0.08, 0.08, 0.95))
					draw_line(c + Vector2(-q, -q) * 0.6, c + Vector2(q, q) * 0.6, Color(1, 0.85, 0.7), 2.5)
					draw_line(c + Vector2(q, -q) * 0.6, c + Vector2(-q, q) * 0.6, Color(1, 0.85, 0.7), 2.5)
				_:
					draw_circle(c, q, Color(0.8, 0.8, 0.8, 0.8))


func _clic(pos: Vector2) -> void:
	if not interattiva or s.is_empty():
		return
	var r = _raggio()
	var meglio = -1
	var dm = r * 1.25
	for pid in mostra_nodo:
		if nascoste.has(pid):
			continue
		var d = a_schermo(mostra_nodo[pid]).distance_to(pos)
		if d < dm:
			dm = d
			meglio = pid
	if meglio >= 0 and pedine_attive.has(meglio):
		pedina_scelta.emit(meglio)
		return
	var nodi = m.mappa(s)["nodi"]
	for n in nodi:
		if nodi_attivi.has(n) and a_schermo(_pos_nodo(n)).distance_to(pos) < r * 1.3:
			nodo_scelto.emit(n)
			return
	if meglio >= 0:
		pedina_scelta.emit(meglio)


func _raggio() -> float:
	return 34.0 * _scala()


func _draw() -> void:
	if s.is_empty() or v3d != null:
		return
	var mp = m.mappa(s)
	var sc = _scala()
	var rett = Rect2(a_schermo(Vector2(-60, -40)), Vector2(1120, 700) * sc)
	Disegni.fondale(self, Rect2(Vector2.ZERO, size), str(mp.get("tema", "")))
	var sfondo = Gioco.immagine(mp, "immagine")
	if sfondo != null:
		draw_texture_rect(sfondo, Rect2(a_schermo(Vector2.ZERO), Vector2(1000, 620) * sc), false)
	else:
		Disegni.fondale(self, rett, str(mp.get("tema", "")))
	var nodi = mp["nodi"]
	var r = _raggio()
	# aloni delle zone
	for n in nodi:
		var zs = nodi[n]["zone"]
		for i in zs.size():
			var col = Color(str(mp["zone"].get(zs[i], {}).get("colore", "#888888")))
			draw_circle(a_schermo(_pos_nodo(n)), r * (2.1 - i * 0.25), Color(col, 0.16))
	# collegamenti
	for n in nodi:
		for v in nodi[n]["vicini"]:
			if str(n) < str(v) and not m._porta_chiusa_fra(s, mp.get("porte", []), str(n), str(v)):
				var a = a_schermo(_pos_nodo(n))
				var b = a_schermo(_pos_nodo(v))
				draw_line(a, b, Color(0, 0, 0, 0.5), 7.0 * sc)
				draw_dashed_line(a, b, Color(Gioco.ORO, 0.55), 3.0 * sc, 10.0 * sc)
	# porte (Heorot): aperta = anello arancio, chiusa = sbarra rossa che taglia il collegamento
	var porte = mp.get("porte", [])
	for i in porte.size():
		var pa_ = a_schermo(_pos_nodo(str(porte[i]["a"])))
		var pb_ = a_schermo(_pos_nodo(str(porte[i]["b"])))
		var mid = (pa_ + pb_) * 0.5
		var dir = (pb_ - pa_).normalized()
		var perp = Vector2(-dir.y, dir.x)
		var chiusa = i < s.get("porte", []).size() and bool(s["porte"][i])
		if chiusa:
			draw_line(pa_, pb_, Color(0.05, 0.02, 0.02, 0.9), 9.0 * sc)
			draw_line(mid - perp * 20.0 * sc, mid + perp * 20.0 * sc, Color("#b8302c"), 10.0 * sc)
			draw_line(mid - perp * 20.0 * sc, mid + perp * 20.0 * sc, Color("#f0c8a0"), 3.0 * sc)
		else:
			draw_arc(mid, 11.0 * sc, 0, TAU, 20, Color("#ff8a2a"), 3.0 * sc)
	# nodi: un anello a spicchi coi colori delle zone
	for n in nodi:
		var c = a_schermo(_pos_nodo(n))
		var zs = nodi[n]["zone"]
		draw_circle(c + Vector2(0, 3) * sc, r * 1.05, Color(0, 0, 0, 0.5))
		for i in zs.size():
			var col = Color(str(mp["zone"].get(zs[i], {}).get("colore", "#888888")))
			var a0 = -PI / 2 + TAU * i / zs.size()
			draw_arc(c, r * 0.92, a0, a0 + TAU / zs.size(), 24, col, r * 0.2)
		draw_circle(c, r * 0.8, Color("#2a2520"))
		draw_circle(c, r * 0.72, Color("#3b342c"))
		if nodi_attivi.has(n):
			var p = 0.5 + 0.5 * sin(_tempo * 5.0)
			draw_circle(c, r * 0.72, Color(Gioco.ORO, 0.35 + 0.3 * p))
			draw_arc(c, r * (1.08 + 0.06 * p), 0, TAU, 32, Color(1, 0.95, 0.7, 0.9), 3.0 * sc)
	# pedine
	_segnalini()
	var ordine = mostra_nodo.keys()
	ordine.sort_custom(func(a, b): return mostra_nodo[a].y < mostra_nodo[b].y)
	for pid in ordine:
		if nascoste.has(pid) or solo_tabellone:
			continue
		_pedina(pid, r)
	# numeri ed effetti che salgono
	for l in lampi:
		var t = l["t"] / l["durata"]
		var c = a_schermo(l["pos"]) + Vector2(0, -r * (1.2 + 1.6 * t))
		var col: Color = l["colore"]
		col.a = 1.0 - t * t
		draw_circle(a_schermo(l["pos"]), r * (1.0 + 1.3 * t), Color(col, 0.25 * (1.0 - t)))
		var fs = int(r * 1.1)
		var ts = Gioco.font_titoli.get_string_size(l["testo"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string_outline(Gioco.font_titoli, c - Vector2(ts.x / 2, 0), l["testo"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(r * 0.22), Color(0, 0, 0, col.a))
		draw_string(Gioco.font_titoli, c - Vector2(ts.x / 2, 0), l["testo"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _pedina(pid: int, r: float) -> void:
	var p = s["pedine"][pid]
	var def = m.def_comb(s, int(p["g"]))
	var c = a_schermo(mostra_nodo[pid])
	if scossa.has(pid):
		c += Vector2(sin(_tempo * 70.0), cos(_tempo * 55.0)) * r * 0.18 * scossa[pid]
	var eroe = p["tipo"] == "eroe"
	var rr = r * (0.92 if eroe else 0.66)
	var sq: Color = Gioco.COLORI_SQUADRA[int(s["giocatori"][int(p["g"])]["squadra"]) % 4]
	if pedine_attive.has(pid) or pedina_sel == pid:
		var pul = 0.5 + 0.5 * sin(_tempo * 5.0)
		draw_arc(c, rr * (1.28 + 0.08 * pul), 0, TAU, 32, Color.WHITE if pedina_sel == pid else Color(1, 0.95, 0.7, 0.95), 4.0 * _scala())
	var tx = Gioco.immagine(def, "ritratto" if eroe else "ritratto_gregario")
	if tx != null:
		draw_circle(c, rr * 1.08, sq)
		draw_texture_rect(tx, Rect2(c - Vector2(rr, rr), Vector2(rr, rr) * 2.0), false)
	else:
		Disegni.medaglione(self, def if eroe else {"colore": def.get("colore", "#555"), "emblema": ""}, c, rr, sq)
	# punti vita: arco attorno alla pedina e numero
	var pv = int(mostra_pv.get(pid, p["pv"]))
	var quota = float(pv) / float(p["pvmax"])
	draw_arc(c, rr * 1.13, -PI / 2, -PI / 2 + TAU, 36, Color(0, 0, 0, 0.6), rr * 0.16)
	draw_arc(c, rr * 1.13, -PI / 2, -PI / 2 + TAU * quota, 36, Gioco.SANGUE.lerp(Gioco.VERDE, quota), rr * 0.16)
	var fs = int(rr * 0.62)
	var txt = str(pv)
	var cc = c + Vector2(rr * 0.82, rr * 0.82)
	draw_circle(cc, rr * 0.42, Gioco.INCHIOSTRO)
	draw_arc(cc, rr * 0.42, 0, TAU, 20, sq, 2.0)
	var ts = Gioco.font_titoli.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(Gioco.font_titoli, cc + Vector2(-ts.x / 2, fs * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Gioco.PERGAMENA)
	# condizioni attive: piccoli dischi colorati
	var i = 0
	for nome in p["stati"]:
		var col = {"guardia": Gioco.ACQUA, "furia": Gioco.SANGUE, "vulnerabile": Gioco.VIOLA, "immobile": Color("#888888")}.get(nome, Gioco.ORO)
		draw_circle(c + Vector2(-rr * 0.9 + i * rr * 0.5, -rr * 1.05), rr * 0.2, Gioco.INCHIOSTRO)
		draw_circle(c + Vector2(-rr * 0.9 + i * rr * 0.5, -rr * 1.05), rr * 0.15, col)
		i += 1
