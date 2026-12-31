class_name Disegni
extends RefCounted
## Disegni originali fatti a codice: emblemi dei combattenti, pedine, fondali delle arene.
## Niente simboli presi dai font: ogni icona è un poligono disegnato qui.


static func _p(c: CanvasItem, centro: Vector2, r: float, punti: Array, colore: Color) -> void:
	var a = PackedVector2Array()
	for p in punti:
		a.append(centro + Vector2(p[0], p[1]) * r)
	c.draw_colored_polygon(a, colore)


## Emblema del combattente dentro un cerchio di raggio r.
static func emblema(c: CanvasItem, nome: String, centro: Vector2, r: float, colore: Color) -> void:
	match nome:
		"martello":
			_p(c, centro, r, [[-0.6, -0.55], [0.35, -0.55], [0.6, -0.3], [0.35, -0.05], [-0.6, -0.05]], colore)
			_p(c, centro, r, [[-0.12, -0.05], [0.12, -0.05], [0.12, 0.75], [-0.12, 0.75]], colore)
		"piuma":
			_p(c, centro, r, [[0.5, -0.75], [0.15, -0.1], [-0.15, 0.3], [-0.5, 0.75], [-0.35, 0.2], [-0.25, -0.25], [0.05, -0.6]], colore)
			c.draw_line(centro + Vector2(0.45, -0.7) * r, centro + Vector2(-0.5, 0.75) * r, colore.darkened(0.4), max(1.5, r * 0.06))
		"arco":
			c.draw_arc(centro + Vector2(-0.25, 0) * r, r * 0.75, -PI / 2.6, PI / 2.6, 20, colore, max(2.0, r * 0.14))
			c.draw_line(centro + Vector2(0.03, -0.7) * r, centro + Vector2(0.03, 0.7) * r, colore, max(1.5, r * 0.05))
			c.draw_line(centro + Vector2(-0.65, 0) * r, centro + Vector2(0.6, 0) * r, colore, max(2.0, r * 0.09))
			_p(c, centro, r, [[0.75, 0], [0.48, -0.16], [0.48, 0.16]], colore)
		"ampolla":
			_p(c, centro, r, [[-0.16, -0.75], [0.16, -0.75], [0.16, -0.25], [0.6, 0.55], [0.45, 0.75], [-0.45, 0.75], [-0.6, 0.55], [-0.16, -0.25]], colore)
			_p(c, centro, r, [[-0.36, 0.28], [0.36, 0.28], [0.5, 0.56], [0.4, 0.66], [-0.4, 0.66], [-0.5, 0.56]], colore.darkened(0.45))
		"ancora":
			c.draw_arc(centro + Vector2(0, -0.55) * r, r * 0.16, 0, TAU, 14, colore, max(2.0, r * 0.1))
			_p(c, centro, r, [[-0.07, -0.4], [0.07, -0.4], [0.07, 0.7], [-0.07, 0.7]], colore)
			_p(c, centro, r, [[-0.35, -0.2], [0.35, -0.2], [0.35, -0.08], [-0.35, -0.08]], colore)
			c.draw_arc(centro + Vector2(0, 0.15) * r, r * 0.55, 0.15, PI - 0.15, 18, colore, max(2.0, r * 0.13))
		"loto":
			for i in 5:
				var a = -PI / 2 + (i - 2) * 0.55
				var d = Vector2(cos(a), sin(a))
				var n = Vector2(-d.y, d.x)
				c.draw_colored_polygon(PackedVector2Array([centro + Vector2(0, 0.45) * r, centro + Vector2(0, 0.45) * r + (d * 0.55 + n * 0.2) * r,
					centro + Vector2(0, 0.45) * r + d * 1.1 * r, centro + Vector2(0, 0.45) * r + (d * 0.55 - n * 0.2) * r]), colore if i % 2 == 0 else colore.darkened(0.2))
			_p(c, centro, r, [[-0.6, 0.5], [0.6, 0.5], [0.4, 0.7], [-0.4, 0.7]], colore)
		_:
			_p(c, centro, r, [[-0.55, -0.6], [0.55, -0.6], [0.55, 0.1], [0, 0.75], [-0.55, 0.1]], colore)
			_p(c, centro, r, [[-0.3, -0.38], [0.3, -0.38], [0.3, 0.02], [0, 0.4], [-0.3, 0.02]], colore.darkened(0.4))


## Medaglione: cerchio col colore del combattente, bordo dorato ed emblema.
static func medaglione(c: CanvasItem, def: Dictionary, centro: Vector2, r: float, bordo: Color = Color("#d9b35c")) -> void:
	var col = Color(str(def.get("colore", "#555555")))
	c.draw_circle(centro + Vector2(0, r * 0.08), r * 1.04, Color(0, 0, 0, 0.45))
	c.draw_circle(centro, r, bordo)
	c.draw_circle(centro, r * 0.9, col.darkened(0.45))
	c.draw_circle(centro, r * 0.82, col)
	var tx = Gioco.immagine(def, "ritratto")
	if tx != null:
		var pts = PackedVector2Array()
		var uvs = PackedVector2Array()
		for i in 40:
			var a = TAU * i / 40.0
			pts.append(centro + Vector2(cos(a), sin(a)) * r * 0.82)
			uvs.append(Vector2(0.5 + cos(a) * 0.5, 0.5 + sin(a) * 0.5))
		c.draw_colored_polygon(pts, Color.WHITE, uvs, tx)
		return
	c.draw_arc(centro, r * 0.82, PI * 1.05, PI * 1.75, 16, col.lightened(0.25), r * 0.07)
	emblema(c, str(def.get("emblema", "")), centro, r * 0.62, Color("#f4ead2"))


## Fondale dell'arena: colori e motivi secondo il tema, disegnati nel rettangolo dato.
static func fondale(c: CanvasItem, rett: Rect2, tema: String) -> void:
	var alto = Color("#2b1c14")
	var basso = Color("#120c0a")
	var motivo = Color("#c8642a")
	match tema:
		"ponte":
			alto = Color("#1d2a33")
			basso = Color("#0e1519")
			motivo = Color("#8fb3c4")
		"giardino":
			alto = Color("#18301f")
			basso = Color("#0c1710")
			motivo = Color("#b9d08a")
	var n = 14
	for i in n:
		var t0 = float(i) / n
		c.draw_rect(Rect2(rett.position.x, rett.position.y + rett.size.y * t0, rett.size.x, rett.size.y / n + 1), alto.lerp(basso, t0))
	# trama leggera: lastre di pietra
	var passo = rett.size.x / 12.0
	for i in 13:
		c.draw_line(rett.position + Vector2(i * passo, 0), rett.position + Vector2(i * passo - rett.size.y * 0.25, rett.size.y), Color(motivo, 0.045), 2)
	for j in 7:
		var y = rett.position.y + j * rett.size.y / 6.0
		c.draw_line(Vector2(rett.position.x, y), Vector2(rett.end.x, y), Color(motivo, 0.04), 2)
	match tema:
		"fucina":
			var centro = rett.get_center()
			for k in 5:
				c.draw_circle(centro, rett.size.y * (0.34 - k * 0.055), Color(motivo, 0.05 + k * 0.012))
		"ponte":
			for k in 9:
				var y = rett.position.y + rett.size.y * (0.08 + k * 0.105)
				c.draw_rect(Rect2(rett.position.x + rett.size.x * 0.4, y, rett.size.x * 0.2, rett.size.y * 0.035), Color(motivo, 0.06))
		"giardino":
			c.draw_arc(rett.get_center(), rett.size.y * 0.33, 0, TAU, 60, Color(motivo, 0.08), 10)
			c.draw_arc(rett.get_center(), rett.size.y * 0.16, 0, TAU, 40, Color(motivo, 0.1), 6)
	# vignetta
	for k in 6:
		var a = 0.07 * (6 - k)
		var d = rett.size.y * 0.03 * (k + 1)
		c.draw_rect(Rect2(rett.position, Vector2(rett.size.x, d)), Color(0, 0, 0, a * 0.5))
		c.draw_rect(Rect2(Vector2(rett.position.x, rett.end.y - d), Vector2(rett.size.x, d)), Color(0, 0, 0, a * 0.5))


## Piccole icone per i comandi (mai caratteri speciali).
static func icona(c: CanvasItem, nome: String, centro: Vector2, r: float, colore: Color) -> void:
	match nome:
		"cuore":
			c.draw_circle(centro + Vector2(-0.3, -0.2) * r, r * 0.36, colore)
			c.draw_circle(centro + Vector2(0.3, -0.2) * r, r * 0.36, colore)
			_p(c, centro, r, [[-0.64, -0.05], [0.64, -0.05], [0, 0.75]], colore)
		"carte":
			_p(c, centro, r, [[-0.55, -0.5], [0.2, -0.7], [0.45, 0.45], [-0.3, 0.65]], colore.darkened(0.3))
			_p(c, centro, r, [[-0.3, -0.65], [0.5, -0.6], [0.45, 0.6], [-0.35, 0.55]], colore)
		"passi":
			_p(c, centro, r, [[-0.6, -0.4], [-0.1, 0], [-0.6, 0.4], [-0.35, 0]], colore)
			_p(c, centro, r, [[0, -0.4], [0.5, 0], [0, 0.4], [0.25, 0]], colore)
		"spada":
			_p(c, centro, r, [[0.7, -0.7], [0.45, -0.1], [-0.2, 0.4], [-0.4, 0.2], [0.1, -0.45]], colore)
			_p(c, centro, r, [[-0.55, 0.1], [-0.1, 0.55], [-0.2, 0.65], [-0.65, 0.2]], colore)
			_p(c, centro, r, [[-0.45, 0.4], [-0.7, 0.75], [-0.6, 0.6]], colore)
		"scudo":
			_p(c, centro, r, [[-0.55, -0.6], [0.55, -0.6], [0.55, 0.1], [0, 0.75], [-0.55, 0.1]], colore)


## Punti ruotati attorno all'origine (per le lame incrociate dell'emblema).
static func _ruota(punti: Array, ang: float) -> Array:
	var out = []
	var cs = cos(ang)
	var sn = sin(ang)
	for p in punti:
		out.append([p[0] * cs - p[1] * sn, p[0] * sn + p[1] * cs])
	return out


## Emblema del gioco: anello dorato e due spade incrociate. `t` va da 0 a 1 (le spade arrivano e si incrociano).
static func emblema_gioco(c: CanvasItem, centro: Vector2, r: float, t: float = 1.0) -> void:
	var oro = Color("#d9b35c")
	var oro_s = Color("#8a6a2a")
	c.draw_circle(centro + Vector2(0, r * 0.05), r * 1.04, Color(0, 0, 0, 0.5))
	c.draw_circle(centro, r, oro_s)
	c.draw_circle(centro, r * 0.94, Color("#1d1722"))
	c.draw_arc(centro, r * 0.94, 0, TAU, 64, oro, max(2.0, r * 0.045))
	c.draw_arc(centro, r * 0.8, 0, TAU, 64, Color(oro, 0.45), max(1.0, r * 0.015))
	# losanghe sull'anello
	for i in 4:
		var a = i * PI / 2
		var q = centro + Vector2(cos(a), sin(a)) * r * 0.94
		_p(c, q, r * 0.1, _ruota([[0, -1], [0.7, 0], [0, 1], [-0.7, 0]], a), oro)
	var e = clamp(t, 0.0, 1.0)
	e = 1.0 - pow(1.0 - e, 3.0)
	for lato in [-1, 1]:
		var ang = lato * (0.62 + (1.0 - e) * 0.9)
		var spada = [
			[-0.045, 0.62], [0.045, 0.62], [0.05, -0.55], [0.0, -0.78], [-0.05, -0.55]]
		var elsa = [[-0.26, 0.5], [0.26, 0.5], [0.26, 0.58], [-0.26, 0.58]]
		var impugn = [[-0.045, 0.58], [0.045, 0.58], [0.045, 0.8], [-0.045, 0.8]]
		var pomo = [[0, 0.78], [0.075, 0.85], [0, 0.92], [-0.075, 0.85]]
		var alone = Color(1, 1, 1, 0.0)
		_p(c, centro, r * 0.92, _ruota(spada, ang), Color("#e9eef2"))
		_p(c, centro, r * 0.92, _ruota([[0.0, -0.78], [0.05, -0.55], [0.0, 0.62], [0.0, 0.62]], ang), Color("#9aa7b2"))
		_p(c, centro, r * 0.92, _ruota(elsa, ang), oro)
		_p(c, centro, r * 0.92, _ruota(impugn, ang), Color("#7a3524"))
		_p(c, centro, r * 0.92, _ruota(pomo, ang), oro)
	# castone al centro dove le lame si incrociano
	c.draw_circle(centro + Vector2(0, -r * 0.02), r * 0.075, oro)
	c.draw_circle(centro + Vector2(0, -r * 0.02), r * 0.04, Color("#b3372f"))


## Filetto dorato con losanga al centro.
static func filetto(c: CanvasItem, centro: Vector2, larghezza: float, colore: Color = Color("#d9b35c")) -> void:
	var m = larghezza / 2.0
	c.draw_line(centro + Vector2(-m, 0), centro + Vector2(-14, 0), colore, 2.0)
	c.draw_line(centro + Vector2(14, 0), centro + Vector2(m, 0), colore, 2.0)
	c.draw_colored_polygon(PackedVector2Array([centro + Vector2(0, -7), centro + Vector2(10, 0), centro + Vector2(0, 7), centro + Vector2(-10, 0)]), colore)
