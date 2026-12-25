class_name Menu
extends Control
## Menu principale illustrato: l'arena al tramonto con i medaglioni dei combattenti.

signal vai(nome, dati)

const VOCI := [
	["Partita rapida", "Un duello subito contro l'IA", "selezione", {"modo": "rapida"}],
	["Gioca contro IA", "Scegli avversari e difficoltà", "selezione", {"modo": "ia"}],
	["Multiplayer online", "Apri una stanza per gli amici", "stanza", {"modo": "online"}],
	["Modalità TV", "TV come tavolo, telefoni come plancia", "stanza", {"modo": "tv"}],
	["Tutorial", "Nove lezioni a turni guidati", "tutorial", {}],
	["Regolamento", "Tutte le regole, con ricerca", "regolamento", {}],
	["Combattenti", "Schede, mazzi e stile di gioco", "galleria", {"modo": "combattenti"}],
	["Espansioni", "Contenuti installati e importati", "galleria", {"modo": "espansioni"}],
	["Editor", "Crea combattenti, carte e arene", "editor", {}],
	["Partite salvate", "Riprendi un duello interrotto", "salvataggi", {}],
	["Impostazioni", "Suoni, velocità, nome", "impostazioni", {}],
]

var _t := 0.0
var griglia: GridContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	griglia = GridContainer.new()
	griglia.add_theme_constant_override("h_separation", 14)
	griglia.add_theme_constant_override("v_separation", 12)
	add_child(griglia)
	for v in VOCI:
		var b = Button.new()
		b.custom_minimum_size = Vector2(300, 72)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			Gioco.suona("tocco")
			vai.emit(v[2], v[3]))
		var box = VBoxContainer.new()
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 0)
		b.add_child(box)
		var t = Gioco.titolo(v[0], 23, Gioco.PERGAMENA)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(t)
		var d = Gioco.etichetta(v[1], 17, Gioco.PERGAMENA_SCURA, 200)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.clip_text = true
		box.add_child(d)
		griglia.add_child(b)
	resized.connect(_disponi)
	_disponi()


func _disponi() -> void:
	var stretto = size.x < size.y or size.x < 900
	griglia.columns = 2 if stretto else 3
	var larg = min(size.x - 40, 1180.0)
	var alt = size.y * (0.56 if stretto else 0.5)
	griglia.position = Vector2((size.x - larg) / 2, size.y - alt - 26)
	griglia.size = Vector2(larg, alt)
	queue_redraw()


func _process(dt: float) -> void:
	_t += dt
	queue_redraw()


func _draw() -> void:
	var w = size.x
	var h = size.y
	# cielo al tramonto
	for i in 24:
		var t = float(i) / 24
		draw_rect(Rect2(0, h * t, w, h / 24 + 1), Color("#3b1d2e").lerp(Color("#120d14"), t) if t > 0.25 else Color("#7a3524").lerp(Color("#3b1d2e"), t * 4))
	draw_circle(Vector2(w * 0.5, h * 0.3), h * 0.2, Color("#e8a04a", 0.18))
	draw_circle(Vector2(w * 0.5, h * 0.3), h * 0.13, Color("#f0c070", 0.3))
	# profilo dell'arena: archi su due ordini
	var base = h * 0.46
	var col = Color("#1a1218")
	var n = 13
	var lw = w / n
	draw_rect(Rect2(0, base - h * 0.2, w, h), col)
	for k in 2:
		for i in n:
			var cx = lw * (i + 0.5)
			var cy = base - h * 0.2 + h * 0.035 + k * h * 0.095
			var rr = lw * 0.3
			draw_circle(Vector2(cx, cy + rr * 0.4), rr, Color("#7a3524", 0.55 - k * 0.2))
			draw_rect(Rect2(cx - rr, cy + rr * 0.4, rr * 2, h * 0.045), Color("#7a3524", 0.55 - k * 0.2))
	for i in n + 1:
		draw_rect(Rect2(lw * i - 5, base - h * 0.225, 10, h * 0.03), col)
	draw_rect(Rect2(0, base, w, h), Color("#140e14"))
	# due lame incrociate e titolo
	var c = Vector2(w * 0.5, h * 0.2)
	var titolo = "ARENA DEI DUELLANTI"
	var fs = int(clamp(w * 0.058, 34, 96))
	var ts = Gioco.font_titoli.get_string_size(titolo, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string_outline(Gioco.font_titoli, c + Vector2(-ts.x / 2, fs * 0.35), titolo, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, Color(0, 0, 0, 0.7))
	draw_string(Gioco.font_titoli, c + Vector2(-ts.x / 2, fs * 0.35), titolo, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Gioco.ORO)
	var sotto = "Duelli tattici fra combattenti che non si somigliano"
	var fs2 = int(clamp(w * 0.02, 18, 30))
	var ts2 = Gioco.font_corsivo.get_string_size(sotto, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2)
	draw_string(Gioco.font_corsivo, c + Vector2(-ts2.x / 2, fs * 0.35 + fs2 * 1.7), sotto, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Gioco.PERGAMENA)
	# i combattenti sugli spalti
	var ids = Gioco.cat["combattenti"].keys()
	var quanti = min(ids.size(), 8)
	var rm = clamp(h * 0.045, 22, 48)
	for i in quanti:
		var x = w * 0.5 + (i - (quanti - 1) / 2.0) * rm * 2.9
		var y = h * 0.385 + sin(_t * 1.3 + i) * 3.0
		Disegni.medaglione(self, Gioco.cat["combattenti"][ids[i]], Vector2(x, y), rm)
