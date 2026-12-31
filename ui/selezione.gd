class_name Selezione
extends Control
## Preparazione del duello: posti (umani o IA), combattenti con scheda, arena, squadre.

signal vai(nome, dati)

const TIPI := ["Umano", "IA Principiante", "IA Intermedia", "IA Maestra", "Nessuno"]
const NESSUNO := 4

var modo := "rapida"
var posti: Array = []          # {tipo: 0 umano, 1..4 IA, 5 nessuno; comb: id, nome}
var avviso: Label
var attivo := 0
var squadre := false
var mappa_id := ""
var col_posti: VBoxContainer
var scheda: Control
var griglia: Control
var riga_mappa: Label
var remoto_fisso := false       # per le stanze: i posti li gestisce la stanza
var su_conferma: Callable


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ids = Gioco.pronti()
	mappa_id = Gioco.cat["mappe"].keys()[0]
	if posti.is_empty():
		posti = [{"tipo": 0, "comb": ids[0], "nome": str(Gioco.imp["nome"])}, {"tipo": 2, "comb": ids[1 % ids.size()], "nome": ""}]
		if modo == "rapida":
			posti[1]["comb"] = ids[1 + randi() % (ids.size() - 1)]
	var sfondo = ColorRect.new()
	sfondo.color = Gioco.INCHIOSTRO
	sfondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sfondo)
	var m = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for l in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + l, 18)
	add_child(m)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	var testa = HBoxContainer.new()
	v.add_child(testa)
	testa.add_child(Gioco.pulsante("Indietro", func(): vai.emit("menu", {})))
	var t = Gioco.titolo({"rapida": "Partita rapida", "ia": "Gioca contro IA"}.get(modo, "Scegli i combattenti"), 34)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	testa.add_child(t)
	testa.add_child(Gioco.pulsante("Comincia il duello", _comincia, 22))
	var corpo = BoxContainer.new()
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 14)
	v.add_child(corpo)
	var sin_ = PanelContainer.new()
	sin_.custom_minimum_size.x = 430
	corpo.add_child(sin_)
	# su schermi verticali (iPad, telefono) i due pannelli vanno uno sopra l'altro
	var disponi = func():
		var vert = size.x < size.y
		corpo.vertical = vert
		sin_.custom_minimum_size.x = 0 if vert else 430
		sin_.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if vert else Control.SIZE_FILL
	resized.connect(disponi)
	disponi.call_deferred()
	var vs = VBoxContainer.new()
	vs.add_theme_constant_override("separation", 8)
	sin_.add_child(vs)
	col_posti = VBoxContainer.new()
	col_posti.add_theme_constant_override("separation", 8)
	vs.add_child(col_posti)
	if modo != "rapida" and not remoto_fisso:
		var hb = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		vs.add_child(hb)
		hb.add_child(Gioco.pulsante("Aggiungi posto", func():
			if posti.size() < 4:
				var ids2 = Gioco.pronti()
				posti.append({"tipo": 2, "comb": ids2[posti.size() % ids2.size()], "nome": ""})
				_rifai(), 18))
		hb.add_child(Gioco.pulsante("Togli posto", func():
			if posti.size() > 2:
				posti.pop_back()
				attivo = min(attivo, posti.size() - 1)
				_rifai(), 18))
		hb.add_child(Gioco.pulsante("Solo IA", func():
			for q in posti:
				if int(q["tipo"]) == 0:
					q["tipo"] = 2
			_rifai(), 18))
		var bs = Gioco.pulsante("Squadre: no", func(): pass, 18)
		bs.pressed.connect(func():
			squadre = not squadre
			bs.text = "Squadre: sì (2 contro 2)" if squadre else "Squadre: no"
			if squadre:
				while posti.size() < 4:
					var ids2 = Gioco.pronti()
					posti.append({"tipo": 2, "comb": ids2[posti.size() % ids2.size()], "nome": ""})
			_rifai())
		vs.add_child(bs)
	var hc = HBoxContainer.new()
	hc.add_theme_constant_override("separation", 8)
	vs.add_child(hc)
	hc.add_child(Gioco.pulsante("Combattente precedente", func(): _cambia_comb(-1), 17))
	hc.add_child(Gioco.pulsante("Combattente successivo", func(): _cambia_comb(1), 17))
	var spazio = Control.new()
	spazio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vs.add_child(spazio)
	vs.add_child(Gioco.titolo("Arena", 22))
	var hm = HBoxContainer.new()
	hm.add_theme_constant_override("separation", 8)
	vs.add_child(hm)
	hm.add_child(Gioco.pulsante("Precedente", func(): _cambia_mappa(-1), 18))
	hm.add_child(Gioco.pulsante("Successiva", func(): _cambia_mappa(1), 18))
	riga_mappa = Gioco.a_capo(Gioco.etichetta("", 19, Gioco.PERGAMENA_SCURA), 380)
	riga_mappa.custom_minimum_size.y = 120
	vs.add_child(riga_mappa)
	var des = PanelContainer.new()
	des.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	des.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_child(des)
	var vd = VBoxContainer.new()
	vd.add_theme_constant_override("separation", 6)
	des.add_child(vd)
	griglia = Control.new()
	griglia.custom_minimum_size.y = 112
	griglia.draw.connect(_disegna_griglia)
	griglia.gui_input.connect(_tocco_griglia)
	vd.add_child(griglia)
	scheda = Control.new()
	scheda.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scheda.clip_contents = true
	scheda.custom_minimum_size.y = 420
	scheda.draw.connect(_disegna_scheda)
	vd.add_child(scheda)
	_rifai()
	_cambia_mappa(0)


## Scorre i combattenti, in ordine alfabetico, per il posto selezionato.
func _cambia_comb(d: int) -> void:
	var ids = Gioco.cat["combattenti"].keys()
	ids.sort_custom(func(a, b): return str(Gioco.cat["combattenti"][a]["nome"]).naturalnocasecmp_to(str(Gioco.cat["combattenti"][b]["nome"])) < 0)
	var i = ids.find(posti[attivo]["comb"])
	for _k in ids.size():
		i = (i + d + ids.size()) % ids.size()
		if not bool(Gioco.cat["combattenti"][ids[i]].get("incompleto", false)):
			break
	posti[attivo]["comb"] = ids[i]
	_rifai()


func _cambia_mappa(d: int) -> void:
	var ks = Gioco.cat["mappe"].keys()
	var i = (ks.find(mappa_id) + d + ks.size()) % ks.size()
	mappa_id = ks[i]
	var mp = Gioco.cat["mappe"][mappa_id]
	riga_mappa.text = "%s\n%s" % [mp["nome"], mp.get("descrizione", "")]


func _rifai() -> void:
	for c in col_posti.get_children():
		c.queue_free()
	for i in posti.size():
		var p = posti[i]
		var blocco = VBoxContainer.new()
		blocco.add_theme_constant_override("separation", 4)
		col_posti.add_child(blocco)
		var riga = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 8)
		blocco.add_child(riga)
		var def = Gioco.cat["combattenti"][p["comb"]]
		var sq = (i % 2) if squadre else i
		var b = Button.new()
		b.toggle_mode = true
		b.button_pressed = i == attivo
		b.custom_minimum_size = Vector2(230, 58)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			attivo = i
			_rifai())
		b.draw.connect(func():
			Disegni.medaglione(b, def, Vector2(30, b.size.y / 2), 21, Gioco.COLORI_SQUADRA[sq % 4])
			b.draw_string(Gioco.font_titoli, Vector2(62, b.size.y / 2 + 7), str(def["eroe"]["nome"]), HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 70, 19, Gioco.PERGAMENA))
		riga.add_child(b)
		if modo == "rapida" and i == 0 or remoto_fisso:
			var e = Gioco.etichetta(str(p.get("etichetta", "Tu")), 19, Gioco.PERGAMENA_SCURA, 150)
			riga.add_child(e)
		else:
			var ob = OptionButton.new()
			ob.custom_minimum_size = Vector2(170, 58)
			ob.add_theme_font_size_override("font_size", 17)
			for k in TIPI.size():
				ob.add_item(TIPI[k], k)
			ob.select(int(p["tipo"]))
			ob.item_selected.connect(func(k):
				p["tipo"] = k
				_rifai())
			riga.add_child(ob)
		if not remoto_fisso and int(p["tipo"]) != NESSUNO:
			var nome = LineEdit.new()
			nome.custom_minimum_size = Vector2(300, 38)
			nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nome.add_theme_font_size_override("font_size", 18)
			nome.placeholder_text = "Nome del posto %d (se vuoto: %s)" % [i + 1, str(def["eroe"]["nome"])]
			nome.text = str(p.get("nome", ""))
			nome.max_length = 24
			nome.text_changed.connect(func(t): p["nome"] = t)
			blocco.add_child(nome)
	var attivi = posti.filter(func(q): return int(q["tipo"]) != NESSUNO).size()
	var umani = posti.filter(func(q): return int(q["tipo"]) == 0).size()
	avviso = Gioco.a_capo(Gioco.etichetta("", 18, Color("#e8a070")), 400)
	avviso.text = "Servono almeno due combattenti in gioco." if attivi < 2 else ("Solo IA: tu guardi il duello." if umani == 0 else "")
	if attivi < 2 or umani == 0:
		col_posti.add_child(avviso)
	griglia.queue_redraw()
	scheda.queue_redraw()


func _raggio_griglia() -> float:
	var n = Gioco.cat["combattenti"].size()
	return min(46.0, (griglia.size.x / max(1, n)) * 0.42)


func _disegna_griglia() -> void:
	var ids = Gioco.cat["combattenti"].keys()
	var r = _raggio_griglia()
	var passo = griglia.size.x / ids.size()
	for i in ids.size():
		var c = Vector2(passo * (i + 0.5), griglia.size.y / 2)
		var scelto = ids[i] == posti[attivo]["comb"]
		if scelto:
			griglia.draw_circle(c, r * 1.22, Color.WHITE)
		var inc = bool(Gioco.cat["combattenti"][ids[i]].get("incompleto", false))
		Disegni.medaglione(griglia, Gioco.cat["combattenti"][ids[i]], c, r)
		if inc:
			griglia.draw_circle(c, r * 1.05, Color(0.35, 0.35, 0.35, 0.82))


func _tocco_griglia(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var ids = Gioco.cat["combattenti"].keys()
		var i = clamp(int(ev.position.x / (griglia.size.x / ids.size())), 0, ids.size() - 1)
		if bool(Gioco.cat["combattenti"][ids[i]].get("incompleto", false)):
			return
		posti[attivo]["comb"] = ids[i]
		Gioco.suona("tocco")
		_rifai()


func _disegna_scheda() -> void:
	disegna_scheda(scheda, Gioco.cat["combattenti"][posti[attivo]["comb"]])


## Scheda completa di un combattente (usata anche nella galleria).
static func disegna_scheda(c: Control, def: Dictionary) -> void:
	var w = c.size.x
	var h = c.size.y
	var col = Color(str(def.get("colore", "#555")))
	c.draw_rect(Rect2(0, 0, w, h), Color(col.darkened(0.7), 0.5))
	var rm = min(h * 0.2, 90.0)
	var cm = Vector2(rm + 24, rm + 22)
	var tx = Gioco.immagine(def, "ritratto")
	if tx != null:
		c.draw_texture_rect(tx, Rect2(cm - Vector2(rm, rm), Vector2(rm, rm) * 2), false)
	else:
		Disegni.medaglione(c, def, cm, rm)
	var x = cm.x + rm + 26
	var larg = w - x - 20
	if bool(def.get("incompleto", false)):
		c.draw_rect(Rect2(0, 0, w, h), Color(0.3, 0.3, 0.3, 0.55))
		c.draw_string(Gioco.font_titoli, Vector2(x, h - 14), "In arrivo: abilità non ancora complete", HORIZONTAL_ALIGNMENT_LEFT, larg, 18, Color("#d9d2c0"))
	var ft = Gioco.font_titoli
	var fs = int(clamp(w * 0.034, 24, 40))
	c.draw_string(ft, Vector2(x, 20 + fs), str(def["nome"]), HORIZONTAL_ALIGNMENT_LEFT, larg, fs, Gioco.ORO)
	c.draw_string(Gioco.font_corsivo, Vector2(x, 26 + fs * 2), "«%s»" % str(def.get("motto", "")), HORIZONTAL_ALIGNMENT_LEFT, larg, 22, Gioco.PERGAMENA)
	# difficoltà: tre tacche
	var y = 44 + fs * 2
	c.draw_string(Gioco.font_testo, Vector2(x, y + 22), "Difficoltà", HORIZONTAL_ALIGNMENT_LEFT, 120, 20, Gioco.PERGAMENA_SCURA)
	for i in 3:
		c.draw_rect(Rect2(x + 110 + i * 34, y + 6, 26, 18), Gioco.ORO if i < int(def.get("difficolta", 1)) else Color(Gioco.ORO_SCURO, 0.35))
	var e = def["eroe"]
	y += 38
	var riga = "%s: %d punti vita · movimento %d · %s" % [e["nome"], int(e["pv"]), int(def.get("mov", 2)), "attacca a distanza" if e.get("distanza", false) else "attacca in mischia"]
	c.draw_string(Gioco.font_testo, Vector2(x, y + 22), riga, HORIZONTAL_ALIGNMENT_LEFT, larg, 21, Gioco.PERGAMENA)
	y += 28
	for gr in def.get("gregari", []):
		var rg = "%s%s: %d punti vita · %s" % ["%d x " % int(gr.get("n", 1)) if int(gr.get("n", 1)) > 1 else "", gr["nome"], int(gr["pv"]), "a distanza" if gr.get("distanza", false) else "in mischia"]
		c.draw_string(Gioco.font_testo, Vector2(x, y + 22), rg, HORIZONTAL_ALIGNMENT_LEFT, larg, 21, Gioco.PERGAMENA)
		y += 28
	if def.get("gregari", []).is_empty():
		c.draw_string(Gioco.font_testo, Vector2(x, y + 22), "Combatte da solo, senza gregari.", HORIZONTAL_ALIGNMENT_LEFT, larg, 21, Gioco.PERGAMENA)
		y += 28
	y = max(y + 14, cm.y + rm + 20)
	c.draw_string(ft, Vector2(24, y + 22), "Stile di gioco", HORIZONTAL_ALIGNMENT_LEFT, w - 48, 22, Gioco.ORO)
	c.draw_multiline_string(Gioco.font_testo, Vector2(24, y + 50), str(def.get("stile", "")), HORIZONTAL_ALIGNMENT_LEFT, w - 48, 21, 3, Gioco.PERGAMENA)
	y += 50 + 26 * ceil(Gioco.font_testo.get_string_size(str(def.get("stile", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x / (w - 48)) + 6
	var cop = _copertura_carte(def)
	if cop != "":
		c.draw_string(Gioco.font_testo, Vector2(24, y + 22), cop, HORIZONTAL_ALIGNMENT_LEFT, w - 48, 20, Gioco.PERGAMENA_SCURA)
		y += 32
	for ab in def.get("abilita", []):
		c.draw_string(ft, Vector2(24, y + 22), "Abilità: %s  (%s)" % [ab["nome"], _stato_abilita(ab)], HORIZONTAL_ALIGNMENT_LEFT, w - 48, 22, Gioco.ORO)
		c.draw_multiline_string(Gioco.font_testo, Vector2(24, y + 50), str(ab["testo"]), HORIZONTAL_ALIGNMENT_LEFT, w - 48, 21, 3, Gioco.PERGAMENA)
		y += 50 + 26 * ceil(Gioco.font_testo.get_string_size(str(ab["testo"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x / (w - 48)) + 6
	# le carte più caratteristiche del mazzo
	var resto = h - y - 12
	if resto > 150:
		var alt = min(resto, 300.0)
		var lc = alt * Carta.PROPORZIONE
		var xx = 24.0
		for voce in def["mazzo"]:
			if voce["c"] in ["finta", "passo_laterale", "sangue_freddo"]:
				continue
			if xx + lc > w - 12:
				break
			Carta.disegna(c, Rect2(xx, y + 8, lc, alt), Gioco.cat["carte"].get(voce["c"], {}))
			xx += lc + 12


## Quanto di un'abilità il motore esegue da solo.
static func _stato_abilita(ab: Dictionary) -> String:
	var a = str(ab.get("auto", ""))
	if a == "completa":
		return "automatica"
	if a == "parziale":
		return "in parte automatica"
	if str(ab.get("quando", "")) != "passiva" and not ab.get("fai", []).is_empty():
		return "automatica"
	return "solo testo: la applichi tu"


## Quante carte del mazzo hanno effetti eseguiti dal motore, fra quelle che hanno un testo.
static func _copertura_carte(def: Dictionary) -> String:
	var con_testo = 0
	var auto = 0
	for voce in def.get("mazzo", []):
		var cd = Gioco.cat["carte"].get(voce["c"], {})
		if str(cd.get("testo", "")).strip_edges() == "":
			continue
		con_testo += int(voce.get("n", 1))
		if not cd.get("fx", []).is_empty():
			auto += int(voce.get("n", 1))
	if con_testo == 0:
		return ""
	return "Carte con testo applicato in automatico: %d su %d. Le altre contano solo i valori." % [auto, con_testo]


func configurazione() -> Dictionary:
	var cfg = {"mappa": mappa_id, "seme": randi(), "giocatori": []}
	var conta = {}
	var k_att = -1
	for i in posti.size():
		var p = posti[i]
		if int(p["tipo"]) == NESSUNO:
			continue
		k_att += 1
		var def = Gioco.cat["combattenti"][p["comb"]]
		var corto = str(def["eroe"]["nome"])
		conta[corto] = int(conta.get(corto, 0)) + 1
		var nome = str(p.get("nome", ""))
		var tipo = int(p["tipo"])
		if nome == "":
			nome = (str(Gioco.imp["nome"]) if posti.filter(func(q): return int(q["tipo"]) == 0).size() == 1 else "Giocatore %d" % (k_att + 1)) if tipo == 0 else corto
		if int(conta[corto]) > 1 and tipo != 0:
			nome += " %d" % int(conta[corto])
		cfg["giocatori"].append({"combattente": p["comb"], "nome": nome, "tipo": str(p.get("tipo_posto", "umano" if tipo == 0 else "bot")),
			"bot": tipo - 1, "squadra": (k_att % 2) if squadre else k_att})
	return cfg


func _comincia() -> void:
	if posti.filter(func(q): return int(q["tipo"]) != NESSUNO).size() < 2:
		return
	if su_conferma.is_valid():
		su_conferma.call(configurazione())
		return
	vai.emit("tavolo", {"cfg": configurazione()})
