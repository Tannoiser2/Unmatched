class_name Stanza
extends Control
## Sala d'attesa di una stanza online. Questo schermo fa da tavolo e da arbitro;
## i giocatori entrano dal telefono inquadrando il codice QR, senza installare nulla.
## Modalità TV: tutti i posti sono telefoni o IA. Online: un posto può essere «questo schermo».

signal vai(nome, dati)

const TIPI := ["Telefono", "Questo schermo", "IA Principiante", "IA Intermedia", "IA Esperta", "IA Maestra"]

var modo := "online"
var rete: Rete
var posti: Array = []        # {tipo: indice in TIPI, comb: id}
var mappa_id := ""
var squadre := false
var ripresa := {}
var corpo: VBoxContainer
var avviso: Label
var colonna: VBoxContainer
var qr: Control
var riga_mappa: Label
var indirizzo := ""
var _partita := false


func _ready() -> void:
	corpo = Schermate.cornice(self, "Modalità TV" if modo == "tv" else "Multiplayer online", _esci)
	avviso = Gioco.a_capo(Gioco.etichetta("Apro la stanza…", 26, Gioco.PERGAMENA), 600)
	avviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avviso.size_flags_vertical = Control.SIZE_EXPAND_FILL
	avviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	corpo.add_child(avviso)
	var ids = Gioco.cat["combattenti"].keys()
	mappa_id = Gioco.cat["mappe"].keys()[0]
	posti = [{"tipo": 0 if modo == "tv" else 1, "comb": ids[0]}, {"tipo": 0, "comb": ids[1 % ids.size()]}]
	if not ripresa.is_empty():
		var c = ripresa["cfg"]
		mappa_id = c["mappa"]
		posti = []
		for g in c["giocatori"]:
			var t = 0 if g.get("tipo", "") == "remoto" else (1 if g.get("tipo", "") == "umano" else 2 + int(g.get("bot", 1)))
			posti.append({"tipo": t, "comb": g["combattente"]})
	rete = Rete.new()
	add_child(rete)
	rete.errore.connect(func(t): avviso.text = t)
	rete.posti_cambiati.connect(func(_p): _rifai())
	_apri()


func _apri() -> void:
	if not await rete.accedi():
		return
	if not await rete.crea_stanza(str(ripresa.get("codice", ""))):
		return
	var base = "https://tannoiser2.github.io/Unmatched/"
	if OS.has_feature("web"):
		var qui = JavaScriptBridge.eval("window.location.origin + window.location.pathname.replace(/[^\\/]*$/, '')", true)
		if qui != null:
			base = str(qui)
	indirizzo = "%stelefono/?stanza=%s" % [base, rete.codice]
	_costruisci()
	_scrivi_cfg()


var _auto := 0


## Per le prove automatiche: parte da sola quando si sono seduti `auto` telefoni.
func prova(arg: Dictionary) -> void:
	_auto = int(arg.get("auto", "0"))
	if _auto > 0:
		for q in posti:
			q["tipo"] = 0  # in prova tutti i posti sono per i telefoni
		_cambiato()


func _process(_dt: float) -> void:
	if _auto > 0 and colonna != null and rete != null and rete.posti.size() >= _auto and not _partita:
		_comincia()


func _esci() -> void:
	if rete != null and not _partita:
		rete.chiudi_stanza()
	vai.emit("menu", {})


func _costruisci() -> void:
	avviso.queue_free()
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_child(hb)
	var sin_ = PanelContainer.new()
	sin_.custom_minimum_size.x = 420
	hb.add_child(sin_)
	var vs = VBoxContainer.new()
	vs.add_theme_constant_override("separation", 8)
	sin_.add_child(vs)
	var t = Gioco.titolo("Stanza %s" % rete.codice, 44)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs.add_child(t)
	qr = Control.new()
	qr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	qr.custom_minimum_size = Vector2(300, 300)
	qr.draw.connect(func():
		var lato = min(qr.size.x, qr.size.y)
		CodiceQR.disegna(qr, indirizzo, Rect2((qr.size - Vector2(lato, lato)) / 2.0, Vector2(lato, lato))))
	vs.add_child(qr)
	var e = Gioco.a_capo(Gioco.etichetta("Inquadra il codice col telefono, oppure apri la pagina «telefono» del gioco e scrivi %s. Non serve installare nulla." % rete.codice, 20, Gioco.PERGAMENA_SCURA), 380)
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs.add_child(e)
	var des = PanelContainer.new()
	des.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(des)
	var vd = VBoxContainer.new()
	vd.add_theme_constant_override("separation", 10)
	des.add_child(vd)
	vd.add_child(Gioco.titolo("Posti al tavolo", 26))
	colonna = VBoxContainer.new()
	colonna.add_theme_constant_override("separation", 8)
	vd.add_child(colonna)
	var riga = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	vd.add_child(riga)
	riga.add_child(Gioco.pulsante("Aggiungi posto", func():
		if posti.size() < 4:
			var ids = Gioco.cat["combattenti"].keys()
			posti.append({"tipo": 0, "comb": ids[posti.size() % ids.size()]})
			_cambiato(), 18))
	riga.add_child(Gioco.pulsante("Togli posto", func():
		if posti.size() > 2:
			posti.pop_back()
			_cambiato(), 18))
	var bs = Gioco.pulsante("Squadre: no", func(): pass, 18)
	bs.pressed.connect(func():
		squadre = not squadre
		bs.text = "Squadre: sì (2 contro 2)" if squadre else "Squadre: no"
		if squadre:
			while posti.size() < 4:
				var ids = Gioco.cat["combattenti"].keys()
				posti.append({"tipo": 0, "comb": ids[posti.size() % ids.size()]})
		_cambiato())
	riga.add_child(bs)
	var spazio = Control.new()
	spazio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vd.add_child(spazio)
	var rm = HBoxContainer.new()
	rm.add_theme_constant_override("separation", 8)
	vd.add_child(rm)
	rm.add_child(Gioco.pulsante("Arena precedente", func(): _mappa(-1), 18))
	rm.add_child(Gioco.pulsante("Arena successiva", func(): _mappa(1), 18))
	riga_mappa = Gioco.etichetta("", 22, Gioco.PERGAMENA, 300)
	riga_mappa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rm.add_child(riga_mappa)
	var via = Gioco.pulsante("Riprendi il duello" if not ripresa.is_empty() else "Comincia il duello", _comincia, 26)
	via.custom_minimum_size.y = 64
	vd.add_child(via)
	vd.add_child(Gioco.a_capo(Gioco.etichetta("I posti «Telefono» rimasti liberi vengono affidati all'IA. Se un telefono si scollega, l'IA gioca al suo posto finché non torna.", 18, Gioco.PERGAMENA_SCURA), 400))
	_mappa(0)
	_rifai()


func _mappa(d: int) -> void:
	var ks = Gioco.cat["mappe"].keys()
	mappa_id = ks[(ks.find(mappa_id) + d + ks.size()) % ks.size()]
	riga_mappa.text = str(Gioco.cat["mappe"][mappa_id]["nome"])
	if d != 0:
		_scrivi_cfg()


func _cambiato() -> void:
	_rifai()
	_scrivi_cfg()


func _rifai() -> void:
	if colonna == null:
		return
	for c in colonna.get_children():
		c.queue_free()
	var ids = Gioco.cat["combattenti"].keys()
	for i in posti.size():
		var p = posti[i]
		var riga = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 8)
		colonna.add_child(riga)
		var seduto = rete.posti.get(str(i), {})
		var comb_id = str(seduto.get("comb", p["comb"])) if int(p["tipo"]) == 0 and not seduto.is_empty() else str(p["comb"])
		if not Gioco.cat["combattenti"].has(comb_id):
			comb_id = str(p["comb"])
		var def = Gioco.cat["combattenti"][comb_id]
		var sq = (i % 2) if squadre else i
		var med = Control.new()
		med.custom_minimum_size = Vector2(56, 56)
		med.draw.connect(func(): Disegni.medaglione(med, def, Vector2(28, 28), 24, Gioco.COLORI_SQUADRA[sq % 4]))
		riga.add_child(med)
		var stato = "Posto %d: %s" % [i + 1, def["eroe"]["nome"]]
		if int(p["tipo"]) == 0:
			stato = "%s, %s" % [seduto.get("name", "?"), def["eroe"]["nome"]] if not seduto.is_empty() else "Posto %d libero: inquadra il codice" % (i + 1)
		var e = Gioco.etichetta(stato, 21, Gioco.PERGAMENA if int(p["tipo"]) != 0 or not seduto.is_empty() else Gioco.ORO, 260)
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		e.clip_text = true
		riga.add_child(e)
		if int(p["tipo"]) != 0:
			riga.add_child(Gioco.pulsante("Cambia", func():
				p["comb"] = ids[(ids.find(p["comb"]) + 1) % ids.size()]
				_cambiato(), 17))
		var ob = OptionButton.new()
		ob.custom_minimum_size = Vector2(200, 50)
		ob.add_theme_font_size_override("font_size", 17)
		for k in TIPI.size():
			ob.add_item(TIPI[k], k)
		ob.select(int(p["tipo"]))
		ob.item_selected.connect(func(k):
			p["tipo"] = k
			_cambiato())
		riga.add_child(ob)


## Dice ai telefoni com'è fatta la stanza: posti aperti e combattenti fra cui scegliere.
func _scrivi_cfg() -> void:
	var aperti = []
	for i in posti.size():
		if int(posti[i]["tipo"]) == 0:
			aperti.append(i)
	var comb = []
	for id in Gioco.cat["combattenti"]:
		var d = Gioco.cat["combattenti"][id]
		# compatto: colore, difficoltà e stile solo se diversi dal comune (la pagina del telefono mette i valori di base)
		var voce = {"id": id, "nome": str(d["nome"]).split(",")[0]}
		if str(d.get("colore", "#557799")) != "#557799":
			voce["colore"] = d["colore"]
		if int(d.get("difficolta", 2)) != 2:
			voce["dif"] = int(d["difficolta"])
		comb.append(voce)
	var cfg = {"mappa": Gioco.cat["mappe"][mappa_id]["nome"], "posti": posti.size(), "squadre": squadre, "comb": comb, "ripresa": not ripresa.is_empty()}
	var testo = JSON.stringify(cfg)
	# la regola del database accetta al massimo 4000 caratteri: un JSON tagliato non si leggerebbe più
	while testo.length() > 3950 and comb.size() > 8:
		comb.pop_back()
		testo = JSON.stringify(cfg)
	rete.aggiorna({"cfg": testo, "open": aperti if not aperti.is_empty() else [-1]})


func _comincia() -> void:
	var cfg = {"mappa": mappa_id, "seme": randi(), "giocatori": []}
	for i in posti.size():
		var p = posti[i]
		var seduto = rete.posti.get(str(i), {})
		var tipo = int(p["tipo"])
		var comb = str(p["comb"])
		var g = {"squadra": (i % 2) if squadre else i}
		if tipo == 0 and not seduto.is_empty():
			if Gioco.cat["combattenti"].has(str(seduto.get("comb", ""))):
				comb = str(seduto["comb"])
			g["tipo"] = "remoto"
			g["nome"] = str(seduto.get("name", "Giocatore %d" % (i + 1))).substr(0, 20)
			g["bot"] = 1
		elif tipo == 1:
			g["tipo"] = "umano"
			g["nome"] = str(Gioco.imp["nome"])
			g["bot"] = -1
		else:
			g["tipo"] = "bot"
			g["bot"] = 1 if tipo == 0 else tipo - 2
			g["nome"] = str(Gioco.cat["combattenti"][comb]["eroe"]["nome"])
		g["combattente"] = comb
		cfg["giocatori"].append(g)
	var stato = {}
	if not ripresa.is_empty():
		cfg = ripresa["cfg"]
		stato = ripresa["stato"]
	_partita = true
	remove_child(rete)
	vai.emit("tavolo", {"cfg": cfg, "stato": stato, "extra": {"rete": rete, "salva": "stanza_" + rete.codice, "stanza": rete.codice}})
