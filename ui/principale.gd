extends Control
## Regia: mostra una schermata alla volta (menu, selezione, tavolo, editor…).
## Per le prove: `-- schermata=<nome> foto=<file.png>` apre una schermata, la fotografa ed esce.

var attuale: Control


func _ready() -> void:
	theme = Gioco.tema
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_window().size_changed.connect(_adatta_scala)
	_adatta_scala()
	var arg = {}
	for a in OS.get_cmdline_user_args():
		var kv = a.split("=")
		if kv.size() == 2:
			arg[kv[0]] = kv[1]
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("window.location.search", true)
		if q != null and str(q).contains("stanza="):
			arg["stanza"] = str(q).split("stanza=")[1].split("&")[0]
	if arg.has("schermata"):
		_prova(arg)
	elif OS.has_feature("web") and arg.has("stanza"):
		vai("menu")
	else:
		vai("splash")


## Su schermi verticali (telefoni) la base di disegno diventa stretta, così testi e carte restano leggibili.
func _adatta_scala() -> void:
	var w = get_window()
	var verticale = w.size.x < w.size.y
	var base = Vector2i(760, 1350) if verticale else Vector2i(1600, 900)
	if w.content_scale_size != base:
		w.content_scale_size = base


func vai(nome: String, dati: Dictionary = {}) -> void:
	if attuale != null:
		attuale.queue_free()
		attuale = null
	var n: Control
	match nome:
		"splash":
			n = Splash.new()
		"menu":
			n = Menu.new()
		"selezione":
			n = Selezione.new()
			n.modo = str(dati.get("modo", "rapida"))
		"tavolo":
			var t = Tavolo.new()
			n = t
			add_child(t)
			t.uscita.connect(func(): vai("menu"))
			t.avvia(dati["cfg"], dati.get("stato", {}), dati.get("extra", {"salva": "automatico"}))
			if not dati.has("extra") or dati["extra"].has("salva"):
				t.stato_cambiato.connect(func(_s): t.salva_automatico())
			attuale = t
			return
		"regolamento":
			n = Regolamento.new()
		"tutorial":
			n = Tutorial.new()
		"galleria":
			n = Galleria.new()
			n.modo = str(dati.get("modo", "combattenti"))
		"editor":
			n = Editor.new()
		"salvataggi":
			n = Salvataggi.new()
		"impostazioni":
			n = Impostazioni.new()
		"stanza":
			n = Stanza.new()
			n.modo = str(dati.get("modo", "online"))
			n.ripresa = dati.get("ripresa", {})
		_:
			n = Menu.new()
	if n.has_signal("vai"):
		n.connect("vai", vai)
	add_child(n)
	attuale = n
	if nome == "regolamento":
		n.apri(str(dati.get("sezione", "scopo")))


func _prova(arg: Dictionary) -> void:
	var nome = str(arg["schermata"])
	var dati = {}
	if arg.has("veloce"):
		Gioco.imp["velocita"] = 4.0
		Gioco.imp["volume"] = 0.0
	if nome == "tavolo" or nome == "tavolo_ia":
		var ids = Gioco.cat["combattenti"].keys()
		dati = {"cfg": {"mappa": str(arg.get("mappa", "sarpedon")), "seme": int(arg.get("seme", "5")), "giocatori": [
			{"combattente": str(arg.get("a", "unmatchedt_spider_man")), "nome": "Stefano", "tipo": "umano" if nome == "tavolo" else "bot", "bot": -1 if nome == "tavolo" else 1},
			{"combattente": str(arg.get("b", "unmatchedt_golden_bat")), "nome": "Golden Bat", "tipo": "bot", "bot": 1}]}, "extra": {}}
		if int(arg.get("giocatori", "2")) == 4:
			dati["cfg"]["giocatori"].append({"combattente": "unmatchedt_bruce_lee", "nome": "Bruce Lee", "tipo": "bot", "bot": 1, "squadra": 0})
			dati["cfg"]["giocatori"].append({"combattente": "unmatchedt_bullseye", "nome": "Bullseye", "tipo": "bot", "bot": 1, "squadra": 1})
			dati["cfg"]["giocatori"][0]["squadra"] = 0
			dati["cfg"]["giocatori"][1]["squadra"] = 1
		nome = "tavolo"
	elif arg.has("modo"):
		dati = {"modo": arg["modo"]}
	elif arg.has("sezione"):
		dati = {"sezione": arg["sezione"]}
	vai(nome, dati)
	if attuale.has_method("prova"):
		attuale.prova(arg)
	var attese = int(arg.get("attesa", "60"))
	for i in attese:
		await get_tree().process_frame
		if arg.has("fino_alla_fine") and attuale is Tavolo and attuale.m.finita(attuale.s) and i % 60 == 0:
			break
	if arg.has("mosse") and attuale is Tavolo:
		# gioca da solo qualche mossa del giocatore umano per vedere il tavolo a partita avviata
		for k in int(arg["mosse"]):
			var t: Tavolo = attuale
			var guard = 0
			while (t.occupato or t.s["attesa"].is_empty() or t.tipo_posto(int(t.s["attesa"]["g"])) != "umano") and guard < 900 and not t.m.finita(t.s):
				await get_tree().process_frame
				guard += 1
			if t.m.finita(t.s):
				break
			t._applica(Gioco.ia.scegli(t.s, 1))
		for i in 150:
			await get_tree().process_frame
	if arg.has("resta"):
		return  # per le prove in rete: il gioco resta aperto e fa da banco
	if arg.has("foto"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(arg["foto"]))
	get_tree().quit()
