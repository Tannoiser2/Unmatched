class_name Splash
extends Control
## Schermata iniziale: le spade si incrociano, compare il titolo. Un tocco o un tasto passa al menu.

signal vai(nome, dati)

var _t := 0.0
var _finito := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(FondaleMenu.new())
	var sopra = Control.new()
	sopra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sopra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sopra.draw.connect(func(): _disegna(sopra))
	add_child(sopra)
	set_process(true)
	get_tree().create_timer(1.1).timeout.connect(func():
		if is_inside_tree():
			Gioco.suona("turno"))


func _process(dt: float) -> void:
	_t += dt
	for c in get_children():
		if c is Control and c is not FondaleMenu:
			c.queue_redraw()
	if _t > 6.5:
		_fine()


func _gui_input(ev: InputEvent) -> void:
	if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
		_fine()


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev.pressed:
		_fine()


func _fine() -> void:
	if _finito or _t < 0.6:
		return
	_finito = true
	Gioco.suona("tocco")
	vai.emit("menu", {})


func _sfuma(a: float, b: float) -> float:
	return clamp((_t - a) / (b - a), 0.0, 1.0)


func _disegna(c: Control) -> void:
	var w = c.size.x
	var h = c.size.y
	var cen = Vector2(w / 2, h * 0.36)
	var r = clamp(min(w, h) * 0.17, 90, 190)
	var e1 = _sfuma(0.2, 1.4)
	var alone = Color(Gioco.ORO, 0.22 * e1)
	c.draw_circle(cen, r * 1.9, Color(alone, alone.a * 0.4))
	c.draw_circle(cen, r * 1.4, Color(alone, alone.a * 0.8))
	c.modulate = Color(1, 1, 1, 1)
	# emblema che compare
	var sc = lerp(0.82, 1.0, 1.0 - pow(1.0 - e1, 3.0))
	Disegni.emblema_gioco(c, cen, r * sc, _sfuma(0.4, 1.6))
	# lampo quando le lame si incrociano
	var lampo = clamp(1.0 - abs(_t - 1.5) / 0.35, 0.0, 1.0)
	if lampo > 0:
		c.draw_circle(cen, r * 0.5 * lampo + 4, Color(1, 0.95, 0.8, 0.5 * lampo))
	# titolo
	var fs = int(clamp(w * 0.095, 54, 150))
	var e2 = _sfuma(1.5, 2.5)
	var titolo = "UNMATCHED"
	var ts = Gioco.font_titoli.get_string_size(titolo, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var pos = Vector2(cen.x - ts.x / 2, cen.y + r * 1.25 + fs * 0.9)
	c.draw_string_outline(Gioco.font_titoli, pos + Vector2(0, (1 - e2) * 14), titolo, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, Color(0, 0, 0, 0.75 * e2))
	c.draw_string(Gioco.font_titoli, pos + Vector2(0, (1 - e2) * 14), titolo, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Gioco.ORO, e2))
	# filetto e sottotitolo
	var e3 = _sfuma(2.3, 3.3)
	Disegni.filetto(c, Vector2(w / 2, pos.y + fs * 0.32), ts.x * 0.9 * e3, Color(Gioco.ORO, e3))
	var sotto = "Duelli tattici fra combattenti che non si somigliano"
	var fs2 = int(clamp(w * 0.021, 18, 32))
	var s2 = Gioco.font_corsivo.get_string_size(sotto, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2)
	c.draw_string(Gioco.font_corsivo, Vector2(w / 2 - s2.x / 2, pos.y + fs * 0.32 + fs2 * 2.0), sotto, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color(Gioco.PERGAMENA, e3))
	# invito
	var e4 = _sfuma(3.2, 4.0)
	if e4 > 0:
		var inv = "Tocca per iniziare"
		var s3 = Gioco.font_titoli.get_string_size(inv, HORIZONTAL_ALIGNMENT_LEFT, -1, 24)
		var pulsa = 0.55 + 0.45 * sin(_t * 3.0)
		c.draw_string(Gioco.font_titoli, Vector2(w / 2 - s3.x / 2, h - 70), inv, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(Gioco.PERGAMENA_SCURA, e4 * pulsa))
