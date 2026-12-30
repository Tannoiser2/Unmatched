class_name Editor
extends Control
## Editor dei contenuti: carte, effetti, combattenti, mazzi, abilità, arene a nodi e zone, espansioni.
## Lavora su un'espansione salvata in user://editor/<id>/espansione.json: il motore la carica
## come le altre, senza toccare il codice. Importa ed esporta lo stesso JSON.

signal vai(nome, dati)

const QUANDO := ["subito", "durante", "dopo", "gioco"]
const NOMI_QUANDO := ["Subito", "Durante", "Dopo", "Quando giocata"]
const OPS := ["pesca", "scarta", "danno", "cura", "muovi", "valore", "annulla", "azione", "stato", "rimescola"]
const NOMI_OPS := ["Pesca carte", "Fa scartare", "Infligge danni", "Cura", "Muove", "Cambia il valore", "Annulla la carta avversaria", "Dà azioni", "Mette una condizione", "Rimescola gli scarti"]
const BERSAGLI := ["io", "avv", "eroe", "alleati", "nemici_adiacenti", "nemici_zona", "scelta_nemico", "scelta_nemico_zona", "scelta_alleato"]
const NOMI_BERSAGLI := ["chi gioca la carta", "l'avversario", "il mio eroe", "tutti i miei", "nemici adiacenti", "nemici nella zona", "un nemico a scelta", "un nemico nella zona", "un mio combattente"]
const STATI := ["guardia", "furia", "vulnerabile", "immobile"]
const CONDIZIONI := [{}, {"vinto": true}, {"vinto": false}, {"adiacente": true}, {"adiacente": false}, {"senza_difesa": true}, {"avv_tipo": "eroe"}, {"avv_tipo": "gregario"}]
const NOMI_CONDIZIONI := ["sempre", "se ho vinto", "se non ho vinto", "se adiacente", "se non adiacente", "se senza difesa", "contro un eroe", "contro un gregario"]
const TIPI := ["attacco", "difesa", "versatile", "stratagemma"]
const CHI := ["tutti", "eroe", "gregario"]
const EMBLEMI := ["martello", "piuma", "arco", "ampolla", "ancora", "loto", "scudo"]
const INNESCHI := ["attiva", "inizio_turno", "fine_turno", "dopo_manovra", "attacca", "difende", "combattimento_vinto", "dopo_attacco", "dopo_combattimento", "scatto"]
const NOMI_INNESCHI := ["A comando (una volta per turno)", "All'inizio del turno", "Alla fine del turno", "Dopo una manovra", "Quando attacca", "Quando difende", "Quando vince un combattimento", "Dopo che attacca", "Quando fa SCATTO"]

var esp := {}
var scheda := "carte"
var scelto := ""
var pagina := 0
var corpo: VBoxContainer
var area: Control
var avviso: Label
var strumento := "sposta"
var zona_attiva := ""
var nodo_sel := ""
var _trascina := ""


func _ready() -> void:
	corpo = Schermate.cornice(self, "Editor", func(): vai.emit("menu", {}))
	var testa = corpo.get_node("Testa")
	for v in [["Carte", "carte"], ["Combattenti", "combattenti"], ["Arene", "mappe"], ["Espansione", "esp"]]:
		testa.add_child(Gioco.pulsante(v[0], func():
			scheda = v[1]
			scelto = ""
			pagina = 0
			_rifai(), 18))
	testa.add_child(Gioco.pulsante("Salva", _salva, 18))
	avviso = Gioco.etichetta("", 18, Gioco.ORO, 400)
	corpo.add_child(avviso)
	area = Control.new()
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_child(area)
	_carica_o_crea()
	_rifai()


## Per le prove: apre una scheda con un contenuto d'esempio già scelto.
func prova(arg: Dictionary) -> void:
	scheda = str(arg.get("scheda", "carte"))
	if scheda == "carte":
		esp["carte"]["prova1"] = {"nome": "Colpo di prova", "tipo": "attacco", "val": 4, "slancio": 2, "chi": "eroe", "testo": "", "fx": [{"quando": "dopo", "op": "danno", "n": 1, "a": "nemici_adiacenti", "se": {"vinto": true}}, {"quando": "durante", "op": "valore", "n": 2, "se": {"adiacente": false}}]}
		esp["carte"]["prova1"]["testo"] = descrivi(esp["carte"]["prova1"]["fx"])
		scelto = "prova1"
	elif scheda == "combattenti":
		esp["combattenti"]["provac"] = Contenuti.comb(Gioco.cat, "riva").duplicate(true)
		scelto = "provac"
	elif scheda == "mappe":
		esp["mappe"]["provam"] = Contenuti.mappa(Gioco.cat, "ponte").duplicate(true)
		scelto = "provam"
	_rifai()


func _carica_o_crea() -> void:
	for e in Gioco.cat["espansioni"].values():
		if str(e["cartella"]).begins_with("user://editor"):
			esp = Contenuti.leggi_json(str(e["cartella"]) + "/espansione.json")
			return
	esp = {"id": "mia_espansione", "nome": "La mia espansione", "autore": str(Gioco.imp["nome"]), "descrizione": "Contenuti creati con l'editor.", "carte": {}, "combattenti": {}, "mappe": {}}


func _salva() -> void:
	var ok = Contenuti.scrivi_json("user://editor/%s/espansione.json" % esp["id"], esp)
	Gioco.ricarica()
	var guai = Contenuti.verifica(Gioco.cat)
	avviso.text = ("Salvato. Da sistemare: " + "; ".join(guai.slice(0, 2))) if not guai.is_empty() else ("Salvato: i contenuti sono già disponibili nel gioco." if ok else "Non riesco a salvare.")


# ───────────────────────── mattoni dei moduli ─────────────────────────

func _riga(su: Control, nome: String, c: Control) -> void:
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.add_child(Gioco.etichetta(nome, 19, Gioco.PERGAMENA_SCURA, 150))
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(c)
	su.add_child(hb)


func _testo(d: Dictionary, k: String, dopo: Callable = Callable()) -> LineEdit:
	var l = LineEdit.new()
	l.text = str(d.get(k, ""))
	l.custom_minimum_size = Vector2(200, 38)
	l.text_changed.connect(func(t):
		d[k] = t
		if dopo.is_valid():
			dopo.call())
	return l


func _numero(d: Dictionary, k: String, minimo: int, massimo: int, dopo: Callable = Callable()) -> SpinBox:
	var s = SpinBox.new()
	s.min_value = minimo
	s.max_value = massimo
	s.value = int(d.get(k, minimo))
	s.custom_minimum_size = Vector2(110, 38)
	s.value_changed.connect(func(v):
		d[k] = int(v)
		if dopo.is_valid():
			dopo.call())
	return s


func _scelta(valori: Array, nomi: Array, attuale, su_cambio: Callable) -> OptionButton:
	var ob = OptionButton.new()
	ob.custom_minimum_size = Vector2(150, 38)
	ob.add_theme_font_size_override("font_size", 16)
	ob.clip_text = true
	var vicino = -1
	for i in valori.size():
		ob.add_item(str(nomi[i]), i)
		if str(valori[i]) == str(attuale):
			vicino = i
	if vicino < 0 and (attuale is float or attuale is int):
		# valore numerico non in elenco: si mostra il più vicino
		vicino = 0
		for i in valori.size():
			if abs(float(valori[i]) - float(attuale)) < abs(float(valori[vicino]) - float(attuale)):
				vicino = i
	if vicino >= 0:
		ob.select(vicino)
	ob.item_selected.connect(func(i): su_cambio.call(valori[i]))
	return ob


func _righe_fx(su: Control, lista: Array, con_quando: bool, dopo: Callable) -> void:
	for i in lista.size():
		var fx = lista[i]
		var hb = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 4)
		su.add_child(hb)
		if con_quando:
			hb.add_child(_scelta(QUANDO, NOMI_QUANDO, fx.get("quando", "dopo"), func(v):
				fx["quando"] = v
				dopo.call()))
		hb.add_child(_scelta(OPS, NOMI_OPS, fx.get("op", "pesca"), func(v):
			fx["op"] = v
			if v == "stato" and not fx.has("nome"):
				fx["nome"] = "guardia"
			dopo.call()))
		hb.add_child(_numero(fx, "n", 0, 9, dopo))
		if str(fx.get("op", "")) in ["pesca", "scarta"]:
			hb.add_child(_scelta(["io", "avv"], ["a me", "all'avversario"], fx.get("chi", "io"), func(v):
				fx["chi"] = v
				dopo.call()))
		else:
			hb.add_child(_scelta(BERSAGLI, NOMI_BERSAGLI, fx.get("a", "avv" if fx.get("op", "") == "danno" else "io"), func(v):
				fx["a"] = v
				dopo.call()))
		if str(fx.get("op", "")) == "stato":
			hb.add_child(_scelta(STATI, STATI, fx.get("nome", "guardia"), func(v):
				fx["nome"] = v
				dopo.call()))
		var ic = 0
		for k in CONDIZIONI.size():
			if JSON.stringify(CONDIZIONI[k]) == JSON.stringify(fx.get("se", {})):
				ic = k
		hb.add_child(_scelta(range(CONDIZIONI.size()), NOMI_CONDIZIONI, ic, func(v):
			if int(v) == 0:
				fx.erase("se")
			else:
				fx["se"] = CONDIZIONI[int(v)].duplicate()
			dopo.call()))
		hb.add_child(Gioco.pulsante("Togli", func():
			lista.remove_at(i)
			_rifai(), 15))
	if lista.size() < 4:
		su.add_child(Gioco.pulsante("Aggiungi effetto", func():
			lista.append({"quando": "dopo" if con_quando else "gioco", "op": "pesca", "n": 1})
			_rifai(), 16))


## Scrive in italiano che cosa fa un elenco di effetti: così il testo della carta è sempre vero.
static func descrivi(lista: Array) -> String:
	var frasi = []
	for fx in lista:
		var n = int(fx.get("n", 1))
		var quando = {"subito": "Subito: ", "durante": "Durante il combattimento: ", "dopo": "Dopo il combattimento: ", "gioco": ""}.get(str(fx.get("quando", "gioco")), "")
		var se = ""
		var c = fx.get("se", {})
		if c.has("vinto"):
			se = "se hai vinto, " if c["vinto"] else "se non hai vinto, "
		elif c.has("adiacente"):
			se = "se il bersaglio è adiacente, " if c["adiacente"] else "se il bersaglio non è adiacente, "
		elif c.has("senza_difesa"):
			se = "se l'avversario non si è difeso, "
		elif c.has("avv_tipo"):
			se = "contro un %s, " % c["avv_tipo"]
		var chi = NOMI_BERSAGLI[max(0, BERSAGLI.find(str(fx.get("a", "avv"))))]
		var f = ""
		match str(fx.get("op", "")):
			"pesca":
				f = ("l'avversario pesca %d." if fx.get("chi", "io") == "avv" else "pesca %d.") % n
			"scarta":
				f = ("l'avversario scarta %d a caso." if fx.get("chi", "io") == "avv" else "scarta %d a caso.") % n
			"danno":
				f = "infliggi %d danni a %s." % [n, chi]
			"cura":
				f = "%s recupera %d punti vita." % [chi, n]
			"muovi":
				f = "muovi %s fino a %d passi." % [chi, n]
			"valore":
				f = "+%d al valore." % n
			"annulla":
				f = "annulla gli effetti della carta avversaria."
			"azione":
				f = "guadagni %d azioni." % n
			"stato":
				f = "%s: %s (%d)." % [chi, fx.get("nome", ""), n]
			"rimescola":
				f = "rimescola gli scarti nel mazzo."
		var frase = quando + se + f
		frasi.append(frase.substr(0, 1).to_upper() + frase.substr(1))
	return " ".join(frasi)


func _elenco(su: Control, voci: Dictionary, nuovo: Callable, da_bozza: Callable = Callable()) -> void:
	var v = VBoxContainer.new()
	v.custom_minimum_size.x = 260
	v.add_theme_constant_override("separation", 4)
	su.add_child(v)
	v.add_child(Gioco.pulsante("Nuovo", nuovo, 17))
	if da_bozza.is_valid():
		v.add_child(Gioco.pulsante("Prendi plancia da correggere", da_bozza, 15))
	var ids = voci.keys()
	var per = 11
	for id in ids.slice(pagina * per, (pagina + 1) * per):
		var b = Button.new()
		b.text = str(voci[id].get("nome", id))
		b.clip_text = true
		b.toggle_mode = true
		b.button_pressed = id == scelto
		b.custom_minimum_size = Vector2(250, 36)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func():
			scelto = id
			_rifai())
		v.add_child(b)
	if ids.size() > per:
		v.add_child(Gioco.pulsante("Altre voci", func():
			pagina = (pagina + 1) % int(ceil(float(ids.size()) / per))
			_rifai(), 16))
	if scelto != "" and voci.has(scelto):
		v.add_child(Gioco.pulsante("Elimina", func():
			voci.erase(scelto)
			scelto = ""
			_rifai(), 16))


func _id_libero(base: String, dove: Dictionary) -> String:
	var b = "%s_%s" % [str(esp["id"]).substr(0, 8), base]
	var n = 1
	while dove.has("%s%d" % [b, n]) or Gioco.cat.get(scheda, {}).has("%s%d" % [b, n]):
		n += 1
	return "%s%d" % [b, n]


func _rifai() -> void:
	for c in area.get_children():
		c.queue_free()
	var hb = HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.add_theme_constant_override("separation", 14)
	area.add_child(hb)
	match scheda:
		"carte":
			_scheda_carte(hb)
		"combattenti":
			_scheda_combattenti(hb)
		"mappe":
			_scheda_mappe(hb)
		"esp":
			_scheda_esp(hb)


# ───────────────────────── carte ─────────────────────────

func _scheda_carte(hb: HBoxContainer) -> void:
	_elenco(hb, esp["carte"], func():
		scelto = _id_libero("carta", esp["carte"])
		esp["carte"][scelto] = {"nome": "Nuova carta", "tipo": "attacco", "val": 3, "slancio": 1, "chi": "tutti", "testo": "", "fx": []}
		_rifai())
	if scelto == "" or not esp["carte"].has(scelto):
		hb.add_child(Gioco.a_capo(Gioco.etichetta("Scegli una carta dall'elenco o creane una nuova. Ogni carta ha un tipo, un valore, uno slancio e fino a quattro effetti: il testo si può far scrivere dall'editor, così corrisponde sempre a ciò che la carta fa davvero.", 21, Gioco.PERGAMENA_SCURA), 400))
		return
	var d = esp["carte"][scelto]
	var anteprima = Control.new()
	anteprima.custom_minimum_size = Vector2(300, 420)
	anteprima.draw.connect(func(): Carta.disegna(anteprima, Rect2(0, 0, 300, 420), d))
	var aggiorna = func(): anteprima.queue_redraw()
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	hb.add_child(v)
	_riga(v, "Nome", _testo(d, "nome", aggiorna))
	var r = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	v.add_child(r)
	r.add_child(_scelta(TIPI, ["Attacco", "Difesa", "Versatile", "Stratagemma"], d.get("tipo", "attacco"), func(x):
		d["tipo"] = x
		aggiorna.call()))
	r.add_child(Gioco.etichetta("Valore", 18, Gioco.PERGAMENA_SCURA, 60))
	r.add_child(_numero(d, "val", 0, 12, aggiorna))
	r.add_child(Gioco.etichetta("Slancio", 18, Gioco.PERGAMENA_SCURA, 60))
	r.add_child(_numero(d, "slancio", 0, 5, aggiorna))
	r.add_child(_scelta(CHI, ["La usano tutti", "Solo l'eroe", "Solo i gregari"], d.get("chi", "tutti"), func(x):
		d["chi"] = x
		aggiorna.call()))
	var campo = _testo(d, "testo", aggiorna)
	_riga(v, "Testo", campo)
	v.add_child(Gioco.titolo("Effetti", 20))
	_righe_fx(v, d["fx"], true, func():
		aggiorna.call())
	v.add_child(Gioco.pulsante("Scrivi il testo dagli effetti", func():
		d["testo"] = descrivi(d["fx"])
		campo.text = d["testo"]
		aggiorna.call(), 16))
	hb.add_child(anteprima)


# ───────────────────────── combattenti ─────────────────────────

func _scheda_combattenti(hb: HBoxContainer) -> void:
	_elenco(hb, esp["combattenti"], func():
		scelto = _id_libero("comb", esp["combattenti"])
		esp["combattenti"][scelto] = {"nome": "Nuovo combattente", "motto": "", "colore": "#557799", "emblema": "scudo", "difficolta": 1, "stile": "", "mov": 2,
			"ia": {"aggressivita": 1.0, "prudenza": 1.0, "distanza": 0}, "eroe": {"nome": "Eroe", "pv": 14, "distanza": false}, "gregari": [], "abilita": [],
			"mazzo": [{"c": "finta", "n": 3}, {"c": "passo_laterale", "n": 3}, {"c": "sangue_freddo", "n": 3}]}
		_rifai())
	if scelto == "" or not esp["combattenti"].has(scelto):
		hb.add_child(Gioco.a_capo(Gioco.etichetta("Un combattente è fatto di un eroe, eventuali gregari, un'abilità speciale e un mazzo. Il mazzo si compone con le carte di tutte le espansioni installate, comprese quelle create qui.", 21, Gioco.PERGAMENA_SCURA), 400))
		return
	var d = esp["combattenti"][scelto]
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 5)
	hb.add_child(v)
	_riga(v, "Nome", _testo(d, "nome"))
	_riga(v, "Motto", _testo(d, "motto"))
	_riga(v, "Stile di gioco", _testo(d, "stile"))
	var r = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	v.add_child(r)
	var cp = ColorPickerButton.new()
	cp.color = Color(str(d.get("colore", "#557799")))
	cp.custom_minimum_size = Vector2(70, 38)
	cp.color_changed.connect(func(c): d["colore"] = "#" + c.to_html(false))
	r.add_child(cp)
	r.add_child(_scelta(EMBLEMI, EMBLEMI, d.get("emblema", "scudo"), func(x): d["emblema"] = x))
	r.add_child(Gioco.etichetta("Difficoltà", 18, Gioco.PERGAMENA_SCURA, 80))
	r.add_child(_numero(d, "difficolta", 1, 3))
	r.add_child(Gioco.etichetta("Movimento", 18, Gioco.PERGAMENA_SCURA, 80))
	r.add_child(_numero(d, "mov", 1, 5))
	var re = HBoxContainer.new()
	re.add_theme_constant_override("separation", 8)
	v.add_child(re)
	re.add_child(Gioco.etichetta("Eroe", 19, Gioco.ORO, 70))
	re.add_child(_testo(d["eroe"], "nome"))
	re.add_child(Gioco.etichetta("Punti vita", 18, Gioco.PERGAMENA_SCURA, 80))
	re.add_child(_numero(d["eroe"], "pv", 1, 40))
	re.add_child(_scelta([false, true], ["In mischia", "A distanza"], d["eroe"].get("distanza", false), func(x): d["eroe"]["distanza"] = x))
	var rg = HBoxContainer.new()
	rg.add_theme_constant_override("separation", 8)
	v.add_child(rg)
	rg.add_child(Gioco.etichetta("Gregari", 19, Gioco.ORO, 70))
	if d["gregari"].is_empty():
		rg.add_child(Gioco.pulsante("Aggiungi gregari", func():
			d["gregari"].append({"nome": "Gregario", "pv": 4, "n": 1, "distanza": false})
			_rifai(), 16))
	else:
		var g = d["gregari"][0]
		rg.add_child(_testo(g, "nome"))
		rg.add_child(Gioco.etichetta("PV", 18, Gioco.PERGAMENA_SCURA, 30))
		rg.add_child(_numero(g, "pv", 1, 20))
		rg.add_child(Gioco.etichetta("Quanti", 18, Gioco.PERGAMENA_SCURA, 50))
		rg.add_child(_numero(g, "n", 1, 4))
		rg.add_child(_scelta([false, true], ["In mischia", "A distanza"], g.get("distanza", false), func(x): g["distanza"] = x))
		rg.add_child(Gioco.pulsante("Togli", func():
			d["gregari"].clear()
			_rifai(), 15))
	var ri = HBoxContainer.new()
	ri.add_theme_constant_override("separation", 8)
	v.add_child(ri)
	ri.add_child(Gioco.etichetta("Come gioca l'IA", 19, Gioco.ORO, 140))
	ri.add_child(_scelta([0.7, 1.0, 1.3], ["Poco aggressiva", "Equilibrata", "Molto aggressiva"], d["ia"].get("aggressivita", 1.0), func(x): d["ia"]["aggressivita"] = x))
	ri.add_child(_scelta([0.7, 1.0, 1.4], ["Spericolata", "Normale", "Prudente"], d["ia"].get("prudenza", 1.0), func(x): d["ia"]["prudenza"] = x))
	ri.add_child(_scelta([0, 1], ["Cerca la mischia", "Tiene le distanze"], d["ia"].get("distanza", 0), func(x): d["ia"]["distanza"] = x))
	v.add_child(Gioco.titolo("Abilità speciale", 20))
	if d["abilita"].is_empty():
		v.add_child(Gioco.pulsante("Aggiungi abilità", func():
			d["abilita"].append({"nome": "Abilità", "testo": "", "quando": "combattimento_vinto", "fai": [{"op": "pesca", "n": 1}]})
			_rifai(), 16))
	else:
		var ab = d["abilita"][0]
		var ra = HBoxContainer.new()
		ra.add_theme_constant_override("separation", 8)
		v.add_child(ra)
		ra.add_child(_testo(ab, "nome"))
		ra.add_child(_scelta(INNESCHI, NOMI_INNESCHI, ab.get("quando", "attiva"), func(x):
			ab["quando"] = x
			if x == "attiva":
				ab["costo_azioni"] = 0))
		ra.add_child(Gioco.pulsante("Togli", func():
			d["abilita"].clear()
			_rifai(), 15))
		var campo = _testo(ab, "testo")
		_riga(v, "Testo", campo)
		_righe_fx(v, ab["fai"], false, func(): pass)
		v.add_child(Gioco.pulsante("Scrivi il testo dagli effetti", func():
			ab["testo"] = NOMI_INNESCHI[max(0, INNESCHI.find(str(ab.get("quando", ""))))] + ": " + descrivi(ab["fai"])
			campo.text = ab["testo"], 16))
	# mazzo
	var vm = VBoxContainer.new()
	vm.custom_minimum_size.x = 380
	vm.add_theme_constant_override("separation", 3)
	hb.add_child(vm)
	var tot = 0
	var conta = {}
	for voce in d["mazzo"]:
		conta[voce["c"]] = int(voce["n"])
		tot += int(voce["n"])
	vm.add_child(Gioco.titolo("Mazzo: %d carte" % tot, 20, Gioco.ORO if tot == 30 else Gioco.SANGUE))
	var tutte = Gioco.cat["carte"].keys()
	for k in esp["carte"]:
		if not (k in tutte):
			tutte.append(k)
	tutte.sort_custom(func(a, b): return int(conta.get(a, 0)) > int(conta.get(b, 0)))
	var per = 12
	for id in tutte.slice(pagina * per, (pagina + 1) * per):
		var def = esp["carte"].get(id, Gioco.cat["carte"].get(id, {}))
		var rr = HBoxContainer.new()
		rr.add_theme_constant_override("separation", 4)
		vm.add_child(rr)
		var e = Gioco.etichetta("%s (%s)" % [def.get("nome", id), str(def.get("tipo", "")).substr(0, 3)], 16, Gioco.PERGAMENA if conta.has(id) else Gioco.PERGAMENA_SCURA, 200)
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		e.clip_text = true
		rr.add_child(e)
		rr.add_child(Gioco.etichetta(str(int(conta.get(id, 0))), 18, Gioco.ORO, 24))
		for passo in [-1, 1]:
			var b = Gioco.pulsante("Meno" if passo < 0 else "Più", func():
				var n = clamp(int(conta.get(id, 0)) + passo, 0, 6)
				d["mazzo"] = d["mazzo"].filter(func(x): return x["c"] != id)
				if n > 0:
					d["mazzo"].append({"c": id, "n": n})
				_rifai(), 14)
			b.custom_minimum_size = Vector2(54, 30)
			rr.add_child(b)
	if tutte.size() > per:
		vm.add_child(Gioco.pulsante("Altre carte", func():
			pagina = (pagina + 1) % int(ceil(float(tutte.size()) / per))
			_rifai(), 15))


# ───────────────────────── arene ─────────────────────────

func _scheda_mappe(hb: HBoxContainer) -> void:
	_elenco(hb, esp["mappe"], func():
		scelto = _id_libero("arena", esp["mappe"])
		esp["mappe"][scelto] = {"nome": "Nuova arena", "descrizione": "", "tema": "fucina",
			"zone": {"z1": {"nome": "Prima zona", "colore": "#b5562a"}, "z2": {"nome": "Seconda zona", "colore": "#3d7f8f"}},
			"nodi": {"n1": {"x": 250, "y": 310, "zone": ["z1"], "vicini": ["n2"]}, "n2": {"x": 750, "y": 310, "zone": ["z2"], "vicini": ["n1"]}}, "partenze": ["n1", "n2"]}
		_rifai(), func():
		# copia la prossima plancia ufficiale rilevata dall'immagine (bozza) per correggerla a mano
		var bozze = Gioco.cat["nascosti"]["mappe"].keys().filter(func(k): return str(k).begins_with("plancia_"))
		bozze = bozze.filter(func(k): return not esp["mappe"].has(k))
		if bozze.is_empty():
			return
		var k = bozze[0]
		var c = Gioco.cat["nascosti"]["mappe"][k].duplicate(true)
		c["immagine"] = "%s/%s" % [c.get("_cartella", ""), c["immagine"]]
		c.erase("da_completare")
		c.erase("_cartella")
		esp["mappe"][k] = c
		scelto = k
		_rifai())
	if scelto == "" or not esp["mappe"].has(scelto):
		hb.add_child(Gioco.a_capo(Gioco.etichetta("Un'arena è una rete di nodi. Scegli uno strumento e tocca il disegno: aggiungi e sposta i nodi, collegali a due a due, assegna le zone e indica i nodi di partenza dei giocatori.", 21, Gioco.PERGAMENA_SCURA), 400))
		return
	var d = esp["mappe"][scelto]
	if zona_attiva == "" or not d["zone"].has(zona_attiva):
		zona_attiva = d["zone"].keys()[0]
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 5)
	hb.add_child(v)
	var r = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	v.add_child(r)
	var en = _testo(d, "nome")
	en.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(en)
	r.add_child(_scelta(["fucina", "ponte", "giardino"], ["Fondale di pietra e fuoco", "Fondale d'acqua e nebbia", "Fondale verde"], d.get("tema", "fucina"), func(x):
		d["tema"] = x
		_rifai()))
	var rs = HBoxContainer.new()
	rs.add_theme_constant_override("separation", 5)
	v.add_child(rs)
	for st in [["Sposta", "sposta"], ["Aggiungi nodo", "nodo"], ["Collega", "collega"], ["Zona", "zona"], ["Partenza", "partenza"], ["Elimina nodo", "elimina"]]:
		var b = Gioco.pulsante(st[0], func():
			strumento = st[1]
			nodo_sel = ""
			_rifai(), 15)
		b.toggle_mode = true
		b.button_pressed = strumento == st[1]
		rs.add_child(b)
	var rz = HBoxContainer.new()
	rz.add_theme_constant_override("separation", 5)
	v.add_child(rz)
	for z in d["zone"]:
		var b = Gioco.pulsante(str(d["zone"][z]["nome"]), func():
			zona_attiva = z
			strumento = "zona"
			_rifai(), 15)
		b.toggle_mode = true
		b.button_pressed = zona_attiva == z
		rz.add_child(b)
	var zd = d["zone"][zona_attiva]
	rz.add_child(_testo(zd, "nome"))
	var cp = ColorPickerButton.new()
	cp.color = Color(str(zd["colore"]))
	cp.custom_minimum_size = Vector2(60, 36)
	cp.color_changed.connect(func(c): zd["colore"] = "#" + c.to_html(false))
	rz.add_child(cp)
	if d["zone"].size() < 6:
		rz.add_child(Gioco.pulsante("Nuova zona", func():
			var k = "z%d" % (d["zone"].size() + 1)
			while d["zone"].has(k):
				k += "b"
			d["zone"][k] = {"nome": "Zona %d" % (d["zone"].size() + 1), "colore": "#7a4f9a"}
			zona_attiva = k
			_rifai(), 15))
	var tela = Control.new()
	tela.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tela.clip_contents = true
	tela.draw.connect(func(): _disegna_tela(tela, d))
	tela.gui_input.connect(func(ev): _tocco_tela(tela, d, ev))
	v.add_child(tela)
	var guida = {"sposta": "Trascina un nodo per spostarlo.", "nodo": "Tocca un punto vuoto per aggiungere un nodo.", "collega": "Tocca due nodi per collegarli o scollegarli.",
		"zona": "Tocca un nodo per metterlo o toglierlo dalla zona scelta.", "partenza": "Tocca un nodo: diventa (o smette di essere) una partenza. L'ordine è quello dei posti.", "elimina": "Tocca un nodo per eliminarlo."}
	v.add_child(Gioco.etichetta(guida[strumento], 17, Gioco.PERGAMENA_SCURA, 400))


func _scala_tela(tela: Control) -> float:
	return min(tela.size.x / 1000.0, tela.size.y / 620.0)


func _su_tela(tela: Control, x: float, y: float) -> Vector2:
	var sc = _scala_tela(tela)
	return (tela.size - Vector2(1000, 620) * sc) / 2.0 + Vector2(x, y) * sc


func _disegna_tela(tela: Control, d: Dictionary) -> void:
	var sc = _scala_tela(tela)
	Disegni.fondale(tela, Rect2(_su_tela(tela, 0, 0), Vector2(1000, 620) * sc), str(d.get("tema", "")))
	var sfondo = Gioco.immagine(d, "immagine")
	if sfondo != null:
		tela.draw_texture_rect(sfondo, Rect2(_su_tela(tela, 0, 0), Vector2(1000, 620) * sc), false)
	var nodi = d["nodi"]
	for n in nodi:
		for vv in nodi[n]["vicini"]:
			if nodi.has(vv) and str(n) < str(vv):
				tela.draw_dashed_line(_su_tela(tela, nodi[n]["x"], nodi[n]["y"]), _su_tela(tela, nodi[vv]["x"], nodi[vv]["y"]), Gioco.ORO, 3, 9)
	for n in nodi:
		var c = _su_tela(tela, nodi[n]["x"], nodi[n]["y"])
		var zs = nodi[n]["zone"]
		for i in zs.size():
			var col = Color(str(d["zone"].get(zs[i], {}).get("colore", "#888888")))
			tela.draw_arc(c, 30 * sc, -PI / 2 + TAU * i / zs.size(), -PI / 2 + TAU * (i + 1) / zs.size(), 20, col, 7 * sc)
		tela.draw_circle(c, 25 * sc, Color.WHITE if n == nodo_sel else Color("#3b342c"))
		var ip = d["partenze"].find(n)
		if ip >= 0:
			tela.draw_string(Gioco.font_titoli, c + Vector2(-8, 9) * sc, str(ip + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * sc), Gioco.ORO)


func _tocco_tela(tela: Control, d: Dictionary, ev: InputEvent) -> void:
	var sc = _scala_tela(tela)
	var nodi = d["nodi"]
	if ev is InputEventMouseMotion and _trascina != "" and nodi.has(_trascina):
		var p = (ev.position - (tela.size - Vector2(1000, 620) * sc) / 2.0) / sc
		nodi[_trascina]["x"] = int(clamp(p.x, 30, 970))
		nodi[_trascina]["y"] = int(clamp(p.y, 30, 590))
		tela.queue_redraw()
		return
	if not (ev is InputEventMouseButton) or ev.button_index != MOUSE_BUTTON_LEFT:
		return
	if not ev.pressed:
		_trascina = ""
		return
	var p = (ev.position - (tela.size - Vector2(1000, 620) * sc) / 2.0) / sc
	var sotto = ""
	for n in nodi:
		if Vector2(nodi[n]["x"], nodi[n]["y"]).distance_to(p) < 38:
			sotto = n
	match strumento:
		"sposta":
			_trascina = sotto
		"nodo":
			if sotto == "" and nodi.size() < 40:
				var k = "n%d" % (nodi.size() + 1)
				while nodi.has(k):
					k += "b"
				nodi[k] = {"x": int(clamp(p.x, 30, 970)), "y": int(clamp(p.y, 30, 590)), "zone": [zona_attiva], "vicini": []}
		"collega":
			if sotto != "":
				if nodo_sel == "" or nodo_sel == sotto:
					nodo_sel = sotto
				else:
					if sotto in nodi[nodo_sel]["vicini"]:
						nodi[nodo_sel]["vicini"].erase(sotto)
						nodi[sotto]["vicini"].erase(nodo_sel)
					else:
						nodi[nodo_sel]["vicini"].append(sotto)
						nodi[sotto]["vicini"].append(nodo_sel)
					nodo_sel = ""
		"zona":
			if sotto != "":
				if zona_attiva in nodi[sotto]["zone"]:
					if nodi[sotto]["zone"].size() > 1:
						nodi[sotto]["zone"].erase(zona_attiva)
				else:
					nodi[sotto]["zone"].append(zona_attiva)
		"partenza":
			if sotto != "":
				if sotto in d["partenze"]:
					d["partenze"].erase(sotto)
				elif d["partenze"].size() < 4:
					d["partenze"].append(sotto)
		"elimina":
			if sotto != "" and nodi.size() > 2:
				for n in nodi:
					nodi[n]["vicini"].erase(sotto)
				nodi.erase(sotto)
				d["partenze"].erase(sotto)
	tela.queue_redraw()


# ───────────────────────── espansione, importa ed esporta ─────────────────────────

func _scheda_esp(hb: HBoxContainer) -> void:
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	hb.add_child(v)
	_riga(v, "Nome", _testo(esp, "nome"))
	_riga(v, "Autore", _testo(esp, "autore"))
	_riga(v, "Descrizione", _testo(esp, "descrizione"))
	v.add_child(Gioco.etichetta("Contiene %d carte, %d combattenti, %d arene." % [esp["carte"].size(), esp["combattenti"].size(), esp["mappe"].size()], 20, Gioco.PERGAMENA, 400))
	var testo = TextEdit.new()
	testo.custom_minimum_size.y = 220
	testo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	testo.placeholder_text = "Per importare: incolla qui il JSON di un'espansione e premi «Importa dal testo»."
	testo.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	v.add_child(testo)
	var r = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	v.add_child(r)
	r.add_child(Gioco.pulsante("Esporta", func():
		var pulita = esp.duplicate(true)
		var js = JSON.stringify(pulita, " ")
		testo.text = js
		DisplayServer.clipboard_set(js)
		Contenuti.scrivi_json("user://esportazioni/%s.json" % esp["id"], esp)
		if OS.has_feature("web"):
			JavaScriptBridge.download_buffer(js.to_utf8_buffer(), "%s.json" % esp["id"], "application/json")
		avviso.text = "Esportata: il JSON è qui sotto, negli appunti e in %s" % ProjectSettings.globalize_path("user://esportazioni"), 18))
	r.add_child(Gioco.pulsante("Importa dal testo", func():
		var x = JSON.parse_string(testo.text)
		if not (x is Dictionary) or not x.has("carte"):
			avviso.text = "Il testo non è un'espansione valida."
			return
		x = Motore.normalizza(x)
		for k in ["carte", "combattenti", "mappe"]:
			if not x.has(k):
				x[k] = {}
		if not x.has("id"):
			x["id"] = "importata"
		esp = x
		_salva()
		_rifai(), 18))
	r.add_child(Gioco.pulsante("Nuova espansione vuota", func():
		esp = {"id": "esp_%d" % (randi() % 100000), "nome": "Nuova espansione", "autore": str(Gioco.imp["nome"]), "descrizione": "", "carte": {}, "combattenti": {}, "mappe": {}}
		_rifai(), 18))
	v.add_child(Gioco.a_capo(Gioco.etichetta("Le immagini di carte e ritratti si aggiungono mettendo i file nella cartella dell'espansione e indicandone il nome nei campi «immagine» e «ritratto» del JSON: lo strumento di importazione lo fa da solo.", 17, Gioco.PERGAMENA_SCURA), 500))
