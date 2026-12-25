class_name Regolamento
extends Control
## Regolamento consultabile: indice, ricerca nel testo, pagine senza scorrimento, schemi disegnati.
## Si apre anche sopra la partita, già alla sezione che serve.

signal vai(nome, dati)

var sopra_il_gioco := false
var indice: VBoxContainer
var cerca: LineEdit
var titolo: Label
var testo: RichTextLabel
var schema: Control
var piede: Label
var sez: Dictionary
var pagina := 0
var esito: Label


func _ready() -> void:
	theme = Gioco.tema
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sfondo = ColorRect.new()
	sfondo.color = Color(Gioco.INCHIOSTRO, 0.985)
	sfondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sfondo)
	var m = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for l in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + l, 14)
	add_child(m)
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	m.add_child(hb)
	var sin_ = VBoxContainer.new()
	sin_.custom_minimum_size.x = 300
	sin_.add_theme_constant_override("separation", 4)
	hb.add_child(sin_)
	sin_.add_child(Gioco.pulsante("Torna alla partita" if sopra_il_gioco else "Indietro", _chiudi, 18))
	cerca = LineEdit.new()
	cerca.placeholder_text = "Cerca nel regolamento"
	cerca.custom_minimum_size.y = 40
	cerca.text_changed.connect(func(_t): _rifai_indice())
	sin_.add_child(cerca)
	esito = Gioco.etichetta("", 16, Gioco.PERGAMENA_SCURA, 280)
	sin_.add_child(esito)
	indice = VBoxContainer.new()
	indice.add_theme_constant_override("separation", 3)
	indice.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sin_.add_child(indice)
	var des = PanelContainer.new()
	des.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(des)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	des.add_child(v)
	titolo = Gioco.titolo("", 34)
	v.add_child(titolo)
	schema = Control.new()
	schema.custom_minimum_size.y = 190
	schema.draw.connect(_disegna_schema)
	v.add_child(schema)
	testo = RichTextLabel.new()
	testo.bbcode_enabled = true
	testo.scroll_active = false
	testo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	testo.custom_minimum_size.x = 400
	v.add_child(testo)
	var riga = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 12)
	v.add_child(riga)
	riga.add_child(Gioco.pulsante("Pagina precedente", func(): _sfoglia(-1), 18))
	piede = Gioco.etichetta("", 18, Gioco.PERGAMENA_SCURA, 200)
	piede.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	piede.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	riga.add_child(piede)
	riga.add_child(Gioco.pulsante("Pagina successiva", func(): _sfoglia(1), 18))
	_rifai_indice()
	resized.connect(_mostra)
	if sez.is_empty():
		apri("scopo")


func apri(id: String) -> void:
	sez = RegoleTesto.sezione(id)
	pagina = 0
	if is_inside_tree() and testo != null:
		_mostra()
		_rifai_indice()


func _chiudi() -> void:
	if sopra_il_gioco:
		queue_free()
	else:
		vai.emit("menu", {})


func _rifai_indice() -> void:
	for c in indice.get_children():
		c.queue_free()
	var q = cerca.text.strip_edges().to_lower()
	var trovate = 0
	for s in RegoleTesto.SEZIONI:
		var dentro = q == "" or str(s["titolo"]).to_lower().contains(q)
		var pag_trovata = -1
		for i in s["pagine"].size():
			if q != "" and str(s["pagine"][i]).to_lower().contains(q):
				dentro = true
				if pag_trovata < 0:
					pag_trovata = i
		if not dentro:
			continue
		trovate += 1
		var b = Button.new()
		b.text = str(s["titolo"])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 17)
		b.custom_minimum_size = Vector2(280, 34)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_pressed = not sez.is_empty() and s["id"] == sez["id"]
		b.pressed.connect(func():
			sez = s
			pagina = max(0, pag_trovata)
			_mostra()
			_rifai_indice())
		indice.add_child(b)
	esito.text = "" if q == "" else ("%d sezioni contengono «%s»" % [trovate, cerca.text] if trovate > 0 else "Nessun risultato")


func _sfoglia(d: int) -> void:
	var n = sez["pagine"].size()
	var p = pagina + d
	if p < 0 or p >= n:
		# oltre l'ultima pagina si passa alla sezione vicina
		var i = RegoleTesto.SEZIONI.find(sez) + d
		if i < 0 or i >= RegoleTesto.SEZIONI.size():
			return
		sez = RegoleTesto.SEZIONI[i]
		pagina = 0 if d > 0 else sez["pagine"].size() - 1
		_rifai_indice()
	else:
		pagina = p
	_mostra()


func _mostra() -> void:
	if sez.is_empty() or testo == null:
		return
	titolo.text = str(sez["titolo"])
	var con_schema = sez.has("schema") and pagina == 0
	schema.visible = con_schema
	schema.queue_redraw()
	var t = str(sez["pagine"][pagina])
	var q = cerca.text.strip_edges()
	if q.length() >= 3:
		var pos = t.to_lower().find(q.to_lower())
		if pos >= 0:
			t = t.substr(0, pos) + "[bgcolor=#8a6a2a]" + t.substr(pos, q.length()) + "[/bgcolor]" + t.substr(pos + q.length())
	# il carattere si adatta allo spazio: mai barre di scorrimento
	var fs = 24
	testo.text = t
	var spazio = size.y - 190 - (200 if con_schema else 0)
	var largo = max(300.0, size.x - 380)
	while fs > 13:
		var righe = 0.0
		for par in t.split("\n"):
			righe += max(1.0, ceil(par.length() * fs * 0.47 / largo))
		if righe * fs * 1.32 <= spazio:
			break
		fs -= 1
	for k in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		testo.add_theme_font_size_override(k, fs)
	piede.text = "%s · pagina %d di %d" % [sez["titolo"], pagina + 1, sez["pagine"].size()]


func _disegna_schema() -> void:
	var w = schema.size.x
	var h = schema.size.y
	var ft = Gioco.font_titoli
	schema.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.3))
	match str(sez.get("schema", "")):
		"arena":
			var p = {"A": Vector2(w * 0.25, h * 0.5), "B": Vector2(w * 0.42, h * 0.28), "C": Vector2(w * 0.6, h * 0.55), "D": Vector2(w * 0.78, h * 0.35)}
			for coppia in [["A", "B"], ["B", "C"], ["C", "D"]]:
				schema.draw_dashed_line(p[coppia[0]], p[coppia[1]], Gioco.ORO, 3, 10)
			var zone = {"A": [Gioco.SANGUE], "B": [Gioco.SANGUE], "C": [Gioco.SANGUE, Gioco.ACQUA], "D": [Gioco.ACQUA]}
			for k in p:
				var zs = zone[k]
				for i in zs.size():
					schema.draw_arc(p[k], 34, -PI / 2 + TAU * i / zs.size(), -PI / 2 + TAU * (i + 1) / zs.size(), 24, zs[i], 8)
				schema.draw_circle(p[k], 28, Color("#3b342c"))
				schema.draw_string(ft, p[k] + Vector2(-10, 11), k, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Gioco.PERGAMENA)
			schema.draw_string(Gioco.font_corsivo, Vector2(w * 0.05, h - 12), "Anello rosso: una zona. Anello azzurro: un'altra. C appartiene a tutte e due.", HORIZONTAL_ALIGNMENT_LEFT, w * 0.9, 19, Gioco.PERGAMENA_SCURA)
		"turno":
			var voci = ["Azione 1", "Azione 2", "Limite di mano", "Tocca al prossimo"]
			var lw = w / voci.size()
			for i in voci.size():
				var r = Rect2(lw * i + 14, h * 0.3, lw - 28, h * 0.4)
				schema.draw_rect(r, Gioco.VELLUTO)
				schema.draw_rect(r, Gioco.ORO, false, 2)
				schema.draw_string(ft, r.position + Vector2(0, r.size.y / 2 + 8), voci[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 21, Gioco.PERGAMENA)
				if i < voci.size() - 1:
					Disegni.icona(schema, "passi", Vector2(lw * (i + 1), h * 0.5), 12, Gioco.ORO)
			schema.draw_string(Gioco.font_corsivo, Vector2(14, h * 0.88), "Ogni azione: manovra, attacco oppure stratagemma.", HORIZONTAL_ALIGNMENT_LEFT, w - 28, 19, Gioco.PERGAMENA_SCURA)
		"combattimento":
			var voci = ["Carta coperta", "Difesa coperta", "Si scoprono", "Subito", "Durante", "Danni", "Dopo"]
			var lw = w / voci.size()
			for i in voci.size():
				var c = Vector2(lw * (i + 0.5), h * 0.42)
				schema.draw_circle(c, 26, Gioco.SANGUE if i in [0, 5] else (Gioco.ACQUA if i == 1 else Gioco.ORO_SCURO))
				schema.draw_string(ft, c + Vector2(-8, 10), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Gioco.PERGAMENA)
				schema.draw_string(Gioco.font_testo, Vector2(lw * i, h * 0.82), voci[i], HORIZONTAL_ALIGNMENT_CENTER, lw, 18, Gioco.PERGAMENA)
				if i < voci.size() - 1:
					schema.draw_line(c + Vector2(32, 0), c + Vector2(lw - 32, 0), Gioco.ORO, 2)
