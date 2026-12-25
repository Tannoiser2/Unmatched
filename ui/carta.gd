class_name Carta
extends Control
## Una carta disegnata. Se il contenuto ha un'immagine (carte importate) mostra quella, intera
## e con le sue proporzioni; altrimenti compone la carta originale: cornice, valore, nome, testo.
## La carta è anche un comando: si clicca per usarla.

signal scelta(carta)

const PROPORZIONE := 0.714

var def: Dictionary = {}
var cid := ""
var attiva := false: set = _set_attiva
var selezionata := false: set = _set_sel
var coperta := false
var dorso_colore := Color("#3a2a44")
var _sopra := false


func _init(d: Dictionary = {}, id: String = "") -> void:
	def = d
	cid = id
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func():
		_sopra = true
		queue_redraw())
	mouse_exited.connect(func():
		_sopra = false
		queue_redraw())


func _set_attiva(v: bool) -> void:
	attiva = v
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if v else Control.CURSOR_ARROW
	queue_redraw()


func _set_sel(v: bool) -> void:
	selezionata = v
	queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		scelta.emit(self)
		accept_event()


func _draw() -> void:
	disegna(self, Rect2(Vector2.ZERO, size), def, coperta, dorso_colore)
	var r = Rect2(Vector2.ZERO, size)
	var raggio = size.x * 0.06
	if selezionata:
		_bordo(r.grow(3), Color.WHITE, 5, raggio)
	elif attiva:
		_bordo(r.grow(2), Gioco.ORO.lightened(0.2 if _sopra else 0.0), 4, raggio)
	elif not coperta and get_meta("spenta", false):
		draw_rect(r, Color(0, 0, 0, 0.45))


func _bordo(r: Rect2, c: Color, w: float, _raggio: float) -> void:
	draw_rect(r, c, false, w)


static func disegna(c: CanvasItem, r: Rect2, d: Dictionary, dorso: bool = false, dorso_col: Color = Color("#3a2a44")) -> void:
	var w = r.size.x
	var h = r.size.y
	var o = r.position
	c.draw_rect(Rect2(o + Vector2(3, 5), r.size), Color(0, 0, 0, 0.4))
	if dorso or d.is_empty():
		var tx_d = Gioco.immagine(d, "dorso") if not d.is_empty() else null
		if tx_d != null:
			c.draw_texture_rect(tx_d, r, false)
			return
		c.draw_rect(r, dorso_col.darkened(0.35))
		c.draw_rect(r.grow(-w * 0.05), dorso_col)
		c.draw_rect(r.grow(-w * 0.05), Gioco.ORO_SCURO, false, max(1.5, w * 0.012))
		Disegni.emblema(c, "", r.get_center(), w * 0.26, Color(Gioco.ORO, 0.75))
		return
	var tx = Gioco.immagine(d, "immagine")
	if tx != null:
		c.draw_texture_rect(tx, r, false)
		return
	var tipo = str(d.get("tipo", "attacco"))
	var col: Color = Gioco.COLORI_TIPO.get(tipo, Gioco.ORO_SCURO)
	c.draw_rect(r, col.darkened(0.55))
	var interno = r.grow(-w * 0.035)
	c.draw_rect(interno, Gioco.PERGAMENA)
	# fascia alta col colore del tipo
	var fascia = Rect2(interno.position, Vector2(interno.size.x, h * 0.3))
	c.draw_rect(fascia, col)
	c.draw_rect(Rect2(fascia.position + Vector2(0, fascia.size.y - h * 0.012), Vector2(fascia.size.x, h * 0.012)), Gioco.ORO)
	var ic = {"attacco": "spada", "difesa": "scudo", "versatile": "spada", "stratagemma": "carte"}[tipo] if tipo in ["attacco", "difesa", "versatile", "stratagemma"] else "carte"
	Disegni.icona(c, ic, fascia.get_center() + Vector2(w * 0.16, 0), h * 0.105, Color(1, 1, 1, 0.22))
	if tipo == "versatile":
		Disegni.icona(c, "scudo", fascia.get_center() + Vector2(w * 0.3, h * 0.03), h * 0.07, Color(1, 1, 1, 0.22))
	# valore
	var ft: Font = Gioco.font_titoli
	if tipo != "stratagemma":
		var cc = o + Vector2(w * 0.2, h * 0.15)
		c.draw_circle(cc, w * 0.135, Gioco.INCHIOSTRO)
		c.draw_circle(cc, w * 0.115, Gioco.PERGAMENA)
		var s = str(int(d.get("val", 0)))
		var fs = int(w * 0.19)
		var ts = ft.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		c.draw_string(ft, cc + Vector2(-ts.x / 2, fs * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.darkened(0.3))
	# nome
	var fn = int(w * 0.082)
	var nome = str(d.get("nome", ""))
	var y = o.y + h * 0.3 + fn * 1.35
	c.draw_multiline_string(ft, Vector2(o.x + w * 0.07, y), nome, HORIZONTAL_ALIGNMENT_CENTER, w * 0.86, fn, 2, Gioco.INCHIOSTRO)
	var righe_nome = 2 if ft.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, fn).x > w * 0.86 else 1
	# tipo e chi la può usare
	var fp = int(w * 0.062)
	var chi = {"tutti": "", "eroe": " · solo eroe", "gregario": " · solo gregari"}.get(str(d.get("chi", "tutti")), "")
	var yt = y + fn * 1.15 * righe_nome - fn * 0.2
	c.draw_string(Gioco.font_corsivo, Vector2(o.x + w * 0.07, yt), str(Gioco.NOMI_TIPO.get(tipo, tipo)) + chi, HORIZONTAL_ALIGNMENT_CENTER, w * 0.86, fp, col.darkened(0.2))
	c.draw_line(Vector2(o.x + w * 0.2, yt + fp * 0.5), Vector2(o.x + w * 0.8, yt + fp * 0.5), Color(Gioco.ORO_SCURO, 0.6), 1.5)
	# testo
	var fx = int(w * 0.066)
	c.draw_multiline_string(Gioco.font_testo, Vector2(o.x + w * 0.08, yt + fp * 0.5 + fx * 1.4), str(d.get("testo", "")), HORIZONTAL_ALIGNMENT_LEFT, w * 0.84, fx, 8, Gioco.INCHIOSTRO)
	# slancio
	var sl = int(d.get("slancio", 0))
	if sl > 0:
		var cs = o + Vector2(w * 0.84, h * 0.915)
		c.draw_circle(cs, w * 0.085, Gioco.INCHIOSTRO)
		Disegni.icona(c, "passi", cs + Vector2(-w * 0.012, -w * 0.045), w * 0.05, Gioco.ORO)
		var ss = str(sl)
		var fss = int(w * 0.085)
		var tss = ft.get_string_size(ss, HORIZONTAL_ALIGNMENT_LEFT, -1, fss)
		c.draw_string(ft, cs + Vector2(-tss.x / 2, fss * 0.75), ss, HORIZONTAL_ALIGNMENT_LEFT, -1, fss, Gioco.PERGAMENA)
