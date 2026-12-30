class_name FondaleMenu
extends Control
## Fondale comune a splash e menu: l'arena (la mappa di gioco) in penombra, vignetta e braci dorate che salgono.

var _t := 0.0
var _braci: Array = []
var _tx: Texture2D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rng = RandomNumberGenerator.new()
	rng.seed = 7
	for i in 46:
		_braci.append([rng.randf(), rng.randf(), rng.randf_range(1.2, 3.6), rng.randf_range(0.015, 0.05), rng.randf() * TAU])


func _ready() -> void:
	for id in ["sarpedon", "yukon"]:
		var m = Gioco.cat["mappe"].get(id, {})
		if m.is_empty():
			continue
		_tx = Gioco.immagine(m, "immagine")
		if _tx != null:
			break


func _process(dt: float) -> void:
	_t += dt
	queue_redraw()


func _draw() -> void:
	var w = size.x
	var h = size.y
	draw_rect(Rect2(0, 0, w, h), Gioco.INCHIOSTRO)
	if _tx != null:
		# la mappa riempie lo schermo e scivola lentamente
		var ts = _tx.get_size()
		var k = max(w / ts.x, h / ts.y) * 1.18
		var sz = ts * k
		var spost = Vector2(sin(_t * 0.05) * (sz.x - w) * 0.45, cos(_t * 0.04) * (sz.y - h) * 0.45)
		draw_texture_rect(_tx, Rect2((Vector2(w, h) - sz) / 2.0 + spost, sz), false, Color(0.55, 0.5, 0.58, 1))
	# velo viola scuro, più denso a sinistra e in basso
	var n = 28
	for i in n:
		var x0 = w * i / n
		var a = lerp(0.9, 0.5, float(i) / n)
		draw_rect(Rect2(x0, 0, w / n + 1, h), Color(Gioco.INCHIOSTRO, a))
	for i in 14:
		var t = float(i) / 14
		draw_rect(Rect2(0, h * (1 - t * 0.35) - h / 14, w, h / 14 + 1), Color(Gioco.INCHIOSTRO, 0.35 * (1 - t) * 0.0 + t * 0.0))
	# vignetta
	for i in 10:
		var m = i * 14.0
		var a = 0.1 * (1.0 - float(i) / 10)
		draw_rect(Rect2(0, 0, w, 14 + m), Color(0, 0, 0, a))
		draw_rect(Rect2(0, h - 14 - m, w, 14 + m), Color(0, 0, 0, a * 1.5))
	# braci
	for b in _braci:
		var y = fposmod(b[1] - _t * b[3], 1.0)
		var x = fposmod(b[0] + sin(_t * 0.4 + b[4]) * 0.01, 1.0)
		var vivo = sin(PI * y)
		var c = Color(Gioco.ORO, 0.55 * vivo * (0.6 + 0.4 * sin(_t * 2.0 + b[4])))
		draw_circle(Vector2(x * w, y * h), b[2], c)
		draw_circle(Vector2(x * w, y * h), b[2] * 2.4, Color(c, c.a * 0.18))
	# cornice dorata sottile
	draw_rect(Rect2(6, 6, w - 12, h - 12), Color(Gioco.ORO_SCURO, 0.7), false, 2.0)
	draw_rect(Rect2(12, 12, w - 24, h - 24), Color(Gioco.ORO_SCURO, 0.3), false, 1.0)
