class_name Tavolo
extends Control
## La partita sullo schermo. Tutto passa da motore.applica(): giocatori locali, IA e telefoni.
## Le carte in mano sono i comandi: si tocca la carta, poi (se serve) chi la usa e il bersaglio.

signal uscita
signal stato_cambiato(stato)

const SEZIONE_REGOLE := {"azione": "turno", "mov": "manovra", "potenzia": "manovra", "difesa": "combattimento", "scarta": "mano",
	"schiera": "preparazione", "sposta_fx": "effetti", "bersaglio": "effetti", "facolt": "effetti",
	"potenzia_att": "combattimento", "scegli_scarto": "effetti", "guarda": "effetti", "scegli_fx": "effetti", "riscatto": "effetti", "vaso": "effetti", "forza": "effetti", "resur": "segnalini", "inventivo": "effetti", "cima": "effetti", "lancia": "effetti", "spendi_quanti": "effetti", "scudo": "segnalini", "scegli_nodo": "segnalini"}

var m: Motore
var s: Dictionary
var cfg: Dictionary
var opzioni_extra := {}
var mappa: MappaVista
var barra: Label
var messaggio: Label
var riga_pulsanti: HBoxContainer
var zona_mano: Control
var plance: Array = []
var sel := {}                 # scelta parziale: carta (def), pedina
var visto_nd := 0
var occupato := false
var _coda_remota: Array = []
var vista_g := -1             # di chi è la mano mostrata
var tenda: Control
var anteprima: Control
var scena_carte: Control      # carte del combattimento in mezzo al tavolo
var _carte_comb := []
var _fine_mostrata := false
var registro: Array = []       # ogni mossa applicata, per il log della partita
var _ripresa := false          # partita ripresa da un salvataggio: il log è incompleto
var filtro_tutorial: Callable  # (opzione) -> bool: quali scelte sono permesse nel tutorial
var dopo_mossa: Callable       # chiamata dopo ogni mossa (tutorial, rete)
var rete = null
var _ultimo_umano := -1
var _tempo_bot := 0.0
var ultima := {}               # l'ultima scelta applicata (serve al tutorial)


func avvia(config: Dictionary, stato: Dictionary = {}, extra: Dictionary = {}) -> void:
	m = Gioco.motore
	cfg = config
	opzioni_extra = extra
	s = stato if not stato.is_empty() else m.nuova_partita(cfg)
	_ripresa = not stato.is_empty()
	visto_nd = int(s["nd"])
	_costruisci()
	mappa.imposta(m, s)
	if extra.has("rete"):
		rete = extra["rete"]
		add_child(rete)
		rete.mossa.connect(mossa_remota)
		rete.pubblica_catalogo(m, s)
	_aggiorna()


func tipo_posto(g: int) -> String:
	return str(cfg["giocatori"][g].get("tipo", "bot" if int(cfg["giocatori"][g].get("bot", -1)) >= 0 else "umano"))


func _umani_locali() -> Array:
	var out = []
	for g in cfg["giocatori"].size():
		if tipo_posto(g) == "umano":
			out.append(g)
	return out


# ───────────────────────── costruzione ─────────────────────────

func _costruisci() -> void:
	theme = Gioco.tema
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mappa = MappaVista.new()
	add_child(mappa)
	mappa.nodo_scelto.connect(_su_nodo)
	mappa.pedina_scelta.connect(_su_pedina)
	if "vista3d=1" in OS.get_cmdline_user_args():
		mappa.alterna_3d.call_deferred()
	for g in cfg["giocatori"].size():
		var p = Plancia.new()
		p.tav = self
		p.g = g
		add_child(p)
		plance.append(p)
	var fascia = PanelContainer.new()
	fascia.name = "Fascia"
	fascia.add_theme_stylebox_override("panel", Gioco.riquadro(Color(Gioco.INCHIOSTRO, 0.96), Gioco.ORO_SCURO, 2, 0, 8))
	add_child(fascia)
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	fascia.add_child(hb)
	hb.add_child(Gioco.pulsante("Menu", _chiedi_uscita, 18))
	hb.add_child(Gioco.pulsante("3D", func(): mappa.alterna_3d(), 18))
	barra = Gioco.titolo("", 24)
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	barra.clip_text = true
	barra.custom_minimum_size.x = 200
	hb.add_child(barra)
	if not _umani_locali().is_empty():
		hb.add_child(Gioco.pulsante("Consiglio", _consiglio, 18))
	hb.add_child(Gioco.pulsante("Regole", _regole, 18))
	zona_mano = Control.new()
	zona_mano.name = "Mano"
	add_child(zona_mano)
	var fondo = Panel.new()
	fondo.name = "Fondo"
	fondo.add_theme_stylebox_override("panel", Gioco.riquadro(Color(Gioco.INCHIOSTRO, 0.92), Gioco.ORO_SCURO, 2, 0, 6))
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zona_mano.add_child(fondo)
	messaggio = Gioco.etichetta("", 24, Gioco.PERGAMENA, 300)
	messaggio.clip_text = true
	zona_mano.add_child(messaggio)
	riga_pulsanti = HBoxContainer.new()
	riga_pulsanti.add_theme_constant_override("separation", 10)
	riga_pulsanti.alignment = BoxContainer.ALIGNMENT_END
	zona_mano.add_child(riga_pulsanti)
	scena_carte = Control.new()
	scena_carte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scena_carte)
	scena_carte.draw.connect(_disegna_scena)
	anteprima = Control.new()
	anteprima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anteprima.visible = false
	add_child(anteprima)
	anteprima.draw.connect(func():
		if anteprima.has_meta("def"):
			Carta.disegna(anteprima, Rect2(Vector2.ZERO, anteprima.size), anteprima.get_meta("def")))
	resized.connect(_disponi)
	_disponi()


func _stretto() -> bool:
	return size.x < 1000 or size.x < size.y


func _disponi() -> void:
	if mappa == null:
		return
	var w = size.x
	var h = size.y
	var hf = 60.0
	var fascia: Control = get_node("Fascia")
	fascia.position = Vector2.ZERO
	fascia.size = Vector2(w, hf)
	var con_mano = not _umani_locali().is_empty()
	var hm = clamp(h * 0.3, 210.0, 320.0) if con_mano else 96.0
	zona_mano.position = Vector2(0, h - hm)
	zona_mano.size = Vector2(w, hm)
	messaggio.position = Vector2(16, 6)
	messaggio.size = Vector2(w * 0.55 - 20, 36)
	riga_pulsanti.position = Vector2(w * 0.55, 4)
	riga_pulsanti.size = Vector2(w * 0.45 - 12, 44)
	var np = plance.size()
	if _stretto():
		var hp = 92.0
		for i in np:
			plance[i].position = Vector2(w * i / np, hf)
			plance[i].size = Vector2(w / np, hp)
		mappa.position = Vector2(0, hf + hp)
		mappa.size = Vector2(w, h - hf - hp - hm)
	else:
		var wp = clamp(w * 0.17, 230.0, 320.0)
		var sin_ = []
		var des = []
		for i in np:
			(sin_ if i % 2 == 0 else des).append(plance[i])
		var alt = h - hf - hm
		for i in sin_.size():
			sin_[i].position = Vector2(0, hf + alt * i / sin_.size())
			sin_[i].size = Vector2(wp, alt / sin_.size())
		for i in des.size():
			des[i].position = Vector2(w - wp, hf + alt * i / des.size())
			des[i].size = Vector2(wp, alt / des.size())
		mappa.position = Vector2(wp, hf)
		mappa.size = Vector2(w - 2 * wp, alt)
	scena_carte.position = mappa.position
	scena_carte.size = mappa.size
	_sistema_mano()


# ───────────────────────── aggiornamento ─────────────────────────

func _aggiorna() -> void:
	# riproduce gli eventi nuovi, poi rimette tutto in pari
	var nuovi = int(s["nd"]) - visto_nd
	visto_nd = int(s["nd"])
	var eventi = []
	if nuovi > 0:
		eventi = s["diario"].slice(max(0, s["diario"].size() - nuovi))
	stato_cambiato.emit(s)
	if rete != null:
		rete.pubblica(m, s)
	_riproduci(eventi)


func _riproduci(eventi: Array) -> void:
	occupato = true
	_pulisci_scelte()
	var vel = 1.0 / max(0.25, float(Gioco.imp["velocita"]))
	for ev in eventi:
		if not ev.has("e"):
			continue
		var e = ev["e"]
		match str(e["k"]):
			"mov":
				var pid = int(e["p"])
				if mappa.mostra_nodo.has(pid):
					Gioco.suona("passo")
					var tw = create_tween()
					tw.tween_method(func(v):
						mappa.mostra_nodo[pid] = v
						mappa.queue_redraw(), mappa.mostra_nodo[pid], mappa._pos_nodo(e["n"]), 0.32 * vel).set_trans(Tween.TRANS_SINE)
					await tw.finished
				else:
					mappa.mostra_nodo[pid] = mappa._pos_nodo(e["n"])
			"att":
				var a = int(e["p"])
				var b = int(e["b"])
				_carte_comb = [{"dorso": true, "g": int(s["pedine"][a]["g"])}]
				scena_carte.queue_redraw()
				Gioco.suona("carta")
				if mappa.mostra_nodo.has(a) and mappa.mostra_nodo.has(b):
					var da: Vector2 = mappa.mostra_nodo[a]
					var verso: Vector2 = da.lerp(mappa.mostra_nodo[b], 0.35)
					var tw = create_tween()
					tw.tween_method(func(v):
						mappa.mostra_nodo[a] = v
						mappa.queue_redraw(), da, verso, 0.16 * vel)
					tw.tween_method(func(v):
						mappa.mostra_nodo[a] = v
						mappa.queue_redraw(), verso, da, 0.2 * vel)
					await tw.finished
			"svela":
				_carte_comb = [{"def": Gioco.cat["carte"].get(e["ca"], {})}]
				if str(e["cd"]) != "":
					_carte_comb.append({"def": Gioco.cat["carte"].get(e["cd"], {})})
				scena_carte.queue_redraw()
				Gioco.suona("carta")
				await get_tree().create_timer(1.15 * vel).timeout
			"carta":
				_carte_comb = [{"def": Gioco.cat["carte"].get(e["c"], {})}]
				scena_carte.queue_redraw()
				Gioco.suona("carta")
				await get_tree().create_timer(1.0 * vel).timeout
			"danno":
				var pid = int(e["p"])
				mappa.mostra_pv[pid] = max(0, int(mappa.mostra_pv.get(pid, 0)) - int(e["n"]))
				mappa.scossa[pid] = 1.0
				mappa.lampo(pid, "-%d" % int(e["n"]), Color("#ff6a55"))
				Gioco.suona("colpo")
				await get_tree().create_timer(0.55 * vel).timeout
			"parata":
				mappa.lampo(int(e["p"]), "Parato", Color("#8fc4ff"))
				Gioco.suona("parata")
				await get_tree().create_timer(0.5 * vel).timeout
			"cura":
				var pid = int(e["p"])
				mappa.mostra_pv[pid] = int(mappa.mostra_pv.get(pid, 0)) + int(e["n"])
				mappa.lampo(pid, "+%d" % int(e["n"]), Color("#8fe08a"))
				Gioco.suona("cura")
				await get_tree().create_timer(0.4 * vel).timeout
			"stato":
				mappa.lampo(int(e["p"]), str(e["nome"]).capitalize(), Gioco.ORO, 0.9)
				await get_tree().create_timer(0.3 * vel).timeout
			"ko":
				Gioco.suona("ko")
				mappa.lampo(int(e["p"]), "Sconfitto", Color.WHITE, 1.4)
				mappa.nascoste[int(e["p"])] = true
				await get_tree().create_timer(0.7 * vel).timeout
		for p in plance:
			p.queue_redraw()
	if s["comb"].is_empty():
		_carte_comb = []
		scena_carte.queue_redraw()
	mappa.sincronizza()
	occupato = false
	_tempo_bot = 0.0
	_dopo()


func _dopo() -> void:
	for p in plance:
		p.queue_redraw()
	if dopo_mossa.is_valid():
		dopo_mossa.call()
	if m.finita(s):
		_mostra_fine()
		return
	var g = int(s["attesa"]["g"])
	barra.text = ("Stanza %s  ·  " % rete.codice if rete != null else "") + "Turno %d  ·  %s  ·  azioni %d" % [int(s["turno"]["n"]), s["giocatori"][int(s["turno"]["g"])]["nome"], int(s["turno"]["azioni"])]
	var umani = _umani_locali()
	if tipo_posto(g) == "umano":
		if umani.size() > 1 and _ultimo_umano != g:
			_mostra_tenda(g)
		_ultimo_umano = g
		vista_g = g
		messaggio.text = str(s["attesa"].get("msg", ""))
		sel = {}
		_prepara_scelte()
	else:
		if umani.size() == 1:
			vista_g = umani[0]
		elif umani.is_empty():
			vista_g = -1
		messaggio.text = "%s sta pensando." % s["giocatori"][g]["nome"] if tipo_posto(g) == "bot" else "In attesa di %s." % s["giocatori"][g]["nome"]
		_sistema_mano()
		_pulsanti([])


func _process(dt: float) -> void:
	# mosse dei telefoni arrivate mentre il tavolo era occupato (animazioni): si applicano appena libero
	if not _coda_remota.is_empty() and not occupato and not s.is_empty() and not m.finita(s) and not s["attesa"].is_empty():
		var q = _coda_remota.pop_front()
		if int(s["attesa"]["g"]) == int(q[0]) and int(s["seq"]) == int(q[1]):
			_applica(int(q[2]))
		return
	if occupato or s.is_empty() or m.finita(s) or s["attesa"].is_empty() or (tenda != null and tenda.visible):
		return
	var g = int(s["attesa"]["g"])
	var tipo = tipo_posto(g)
	if tipo == "bot" or (tipo == "remoto" and rete != null and rete.assente(g)):
		_tempo_bot += dt
		if _tempo_bot >= 0.55 / max(0.25, float(Gioco.imp["velocita"])):
			_tempo_bot = -99.0
			var liv = int(cfg["giocatori"][g].get("bot", 1))
			_applica(Gioco.ia.scegli(s, liv if liv >= 0 else 1))


## Mossa arrivata da un telefono: vale solo se è il suo turno e la mossa è quella attesa adesso.
func mossa_remota(g: int, seq: int, indice: int) -> bool:
	if m.finita(s):
		return false
	if occupato or s["attesa"].is_empty():
		# la mossa non va persa: resta in coda e si applica quando il tavolo è libero
		_coda_remota.append([g, seq, indice])
		return false
	if int(s["attesa"]["g"]) != g or int(s["seq"]) != seq:
		return false
	return _applica(indice)


func _applica(i: int) -> bool:
	if occupato or i < 0 or i >= m.opzioni(s).size():
		return false
	var opz_ora = m.opzioni(s)
	ultima = opz_ora[i].duplicate()
	ultima["_g"] = int(s["attesa"]["g"])
	var voce = {"seq": int(s["seq"]), "turno": int(s["turno"]["n"]), "g": int(s["attesa"]["g"]), "tipo": str(s["attesa"]["tipo"]),
		"i": i, "n": opz_ora.size(), "scelta": opz_ora[i].duplicate(true), "pv": [], "mano": []}
	for pe in s["pedine"]:
		voce["pv"].append(int(pe["pv"]))
	for gg in s["giocatori"]:
		voce["mano"].append(gg["mano"].size())
	if not m.applica(s, i):
		return false
	registro.append(voce)
	_aggiorna()
	return true


# ───────────────────────── scelte del giocatore ─────────────────────────

func _opz_valide() -> Array:
	var out = []
	var opz = m.opzioni(s)
	for i in opz.size():
		var o = opz[i]
		if filtro_tutorial.is_valid() and not filtro_tutorial.call(o):
			continue
		var ok = true
		if sel.has("c") and str(s["carte"].get(str(o.get("c", "")), "")) != str(sel["c"]):
			ok = false
		if sel.has("p") and int(o.get("p", -1)) != int(sel["p"]):
			ok = false
		if ok:
			out.append(i)
	return out


func _pulisci_scelte() -> void:
	mappa.nodi_attivi = {}
	mappa.pedine_attive = {}
	mappa.pedina_sel = -1
	for c in zona_mano.get_children():
		if c is Carta:
			c.attiva = false
			c.selezionata = false


func _prepara_scelte() -> void:
	_sistema_mano()
	_pulisci_scelte()
	var opz = m.opzioni(s)
	var valide = _opz_valide()
	if valide.size() == 1 and not sel.is_empty():
		_applica(valide[0])
		return
	var carte_ok = {}
	var semplici = []
	for i in valide:
		var o = opz[i]
		if o.has("c") and not sel.has("c"):
			carte_ok[s["carte"][o["c"]]] = true
		elif o.has("p") and not sel.has("p") and _piu_pedine(valide, opz):
			mappa.pedine_attive[int(o["p"])] = true
		elif o.has("b"):
			mappa.pedine_attive[int(o["b"])] = true
		elif o.has("n"):
			mappa.nodi_attivi[o["n"]] = true
			if o.has("p"):
				mappa.pedina_sel = int(o["p"])
		elif not o.has("c"):
			semplici.append(i)
	# in manovra: prima si sceglie chi muovere
	if str(s["attesa"]["tipo"]) == "mov" and not sel.has("p"):
		mappa.nodi_attivi = {}
		mappa.pedina_sel = -1
		for i in valide:
			if opz[i].has("p"):
				mappa.pedine_attive[int(opz[i]["p"])] = true
	if sel.has("p"):
		mappa.pedina_sel = int(sel["p"])
	for c in zona_mano.get_children():
		if c is Carta:
			c.attiva = carte_ok.has(c.get_meta("d"))
			c.selezionata = sel.has("c") and str(sel["c"]) == str(c.get_meta("d"))
			c.set_meta("spenta", not carte_ok.is_empty() and not c.attiva and not c.selezionata)
	var voci = []
	for i in semplici:
		voci.append([_nome_opzione(opz[i]), i])
	if not sel.is_empty():
		voci.append(["Annulla", -1])
	_pulsanti(voci)
	mappa.queue_redraw()


func _piu_pedine(valide: Array, opz: Array) -> bool:
	var viste = {}
	for i in valide:
		if opz[i].has("p"):
			viste[int(opz[i]["p"])] = true
	return viste.size() > 1


func _nome_opzione(o: Dictionary) -> String:
	match str(o["t"]):
		"manovra":
			return "Manovra"
		"abilita":
			return m.def_comb(s, int(s["attesa"]["g"]))["abilita"][int(o["i"])]["nome"]
		"fine_mov":
			return "Fine movimento"
		"chiudi_porta":
			return "Chiudi: " + str(m.mappa(s)["porte"][int(o["porta"])].get("nome", "porta"))
		"apri_porta":
			return "Apri (-1 mov): " + str(m.mappa(s)["porte"][int(o["porta"])].get("nome", "porta"))
		"no":
			return "Non scarto"
		"nessuna":
			return "Nessuna difesa"
		"resta":
			return "Resta qui"
		"si":
			return "Sì"
		"no_fx":
			return "No"
		"no_potenzia":
			return "Non potenziare"
		"effetto":
			return str(o["nome"])
		"vaso_si":
			return "Apro un'altra"
		"vaso_no":
			return "Mi fermo"
		"paga_riscatto":
			return "Pago"
		"no_riscatto":
			return "Non pago"
		"quanti":
			return "Spendo %d" % int(o["n"])
		"potenzia_cieco":
			return "Scatto alla cieca"
		"scudo_no":
			return "Subisco tutto io"
		"scudo_k":
			return "%d agli Arcieri" % int(o["k"])
		"scarto", "vedi", "vedi_scarta", "lancia_carta", "forza_carta":
			return m.def_carta(s, o["s"])["nome"]
		"inv_si":
			return "Pesco una in più"
		"inv_no":
			return "Pesco normalmente"
		"fuoco_infernale":
			return "Fuoco infernale (-1): movimento 4, brucia chi attraversi"
		"cima_di":
			return "Mazzo di " + str(s["giocatori"][int(o["j"])]["nome"])
		"cima_resta":
			return "Lascia in cima: " + m.def_carta(s, o["s"])["nome"]
		"cima_fondo":
			return "Metti in fondo: " + m.def_carta(s, o["s"])["nome"]
	return str(o["t"]).capitalize()


func _pulsanti(voci: Array) -> void:
	for c in riga_pulsanti.get_children():
		c.queue_free()
	for v in voci:
		var i = int(v[1])
		var b = Gioco.pulsante(str(v[0]), func():
			if i < 0:
				sel = {}
				_prepara_scelte()
			else:
				_applica(i), 20)
		riga_pulsanti.add_child(b)


func _su_carta(c: Carta) -> void:
	if occupato or not c.attiva:
		if not c.attiva and not occupato:
			Gioco.suona("errore")
		return
	Gioco.suona("carta")
	sel = {"c": c.get_meta("d")}
	_prepara_scelte()


func _su_pedina(pid: int) -> void:
	if occupato or s["attesa"].is_empty() or tipo_posto(int(s["attesa"]["g"])) != "umano":
		return
	var opz = m.opzioni(s)
	var valide = _opz_valide()
	# bersaglio?
	for i in valide:
		if opz[i].has("b") and int(opz[i]["b"]) == pid and (not opz[i].has("p") or sel.has("p") or not _piu_pedine(valide, opz)):
			var quante = 0
			var quale = -1
			for j in valide:
				if int(opz[j].get("b", -1)) == pid:
					quante += 1
					quale = j
			if quante == 1:
				_applica(quale)
				return
	for i in valide:
		if opz[i].has("p") and int(opz[i]["p"]) == pid:
			sel["p"] = pid
			Gioco.suona("tocco")
			_prepara_scelte()
			return
	if sel.has("p") and str(s["attesa"]["tipo"]) == "mov":
		sel.erase("p")
		_prepara_scelte()


func _su_nodo(n: String) -> void:
	if occupato:
		return
	var opz = m.opzioni(s)
	for i in _opz_valide():
		if str(opz[i].get("n", "")) == n:
			_applica(i)
			return


func _sistema_mano() -> void:
	for c in zona_mano.get_children():
		if c is Carta:
			c.queue_free()
	if vista_g < 0 or s.is_empty() or (tenda != null and tenda.visible):
		_diario_grande()
		return
	var mano = s["giocatori"][vista_g]["mano"]
	var n = mano.size()
	if n == 0:
		return
	var alt = zona_mano.size.y - 58.0
	var larg = alt * Carta.PROPORZIONE
	var spazio = zona_mano.size.x - 24.0
	var passo = min(larg + 10.0, (spazio - larg) / max(1, n - 1))
	var x0 = (zona_mano.size.x - (passo * (n - 1) + larg)) / 2.0
	var ordinata = mano.duplicate()
	ordinata.sort_custom(func(a, b): return str(s["carte"][a]) < str(s["carte"][b]))
	for i in n:
		var cid = ordinata[i]
		var c = Carta.new(m.def_carta(s, cid), cid)
		c.set_meta("d", s["carte"][cid])
		c.position = Vector2(x0 + passo * i, 52)
		c.size = Vector2(larg, alt)
		c.scelta.connect(_su_carta)
		c.mouse_entered.connect(_mostra_anteprima.bind(c))
		c.mouse_exited.connect(func(): anteprima.visible = false)
		zona_mano.add_child(c)


func _diario_grande() -> void:
	# senza mano da mostrare (TV, solo IA): le ultime righe del diario
	var righe = []
	for r in s.get("diario", []).slice(-2):
		righe.append(r["t"])
	if vista_g < 0 and not s.is_empty() and not m.finita(s):
		messaggio.text = "  ".join(righe)


func _mostra_anteprima(c: Carta) -> void:
	if size.x < 900:
		return
	var alt = min(size.y * 0.5, 520.0)
	anteprima.size = Vector2(alt * Carta.PROPORZIONE, alt)
	var x = clamp(zona_mano.position.x + c.position.x + c.size.x / 2 - anteprima.size.x / 2, 8, size.x - anteprima.size.x - 8)
	anteprima.position = Vector2(x, zona_mano.position.y - alt - 12)
	anteprima.set_meta("def", c.def)
	anteprima.visible = true
	anteprima.queue_redraw()


func _disegna_scena() -> void:
	if _carte_comb.is_empty():
		return
	var alt = min(scena_carte.size.y * 0.62, 430.0)
	var larg = alt * Carta.PROPORZIONE
	var n = _carte_comb.size()
	var tot = larg * n + 30.0 * (n - 1)
	var x = (scena_carte.size.x - tot) / 2.0
	var y = (scena_carte.size.y - alt) / 2.0
	scena_carte.draw_rect(Rect2(Vector2.ZERO, scena_carte.size), Color(0, 0, 0, 0.35))
	for i in n:
		var cc = _carte_comb[i]
		Carta.disegna(scena_carte, Rect2(x + i * (larg + 30.0), y, larg, alt), cc.get("def", {}), cc.get("dorso", false))


# ───────────────────────── tenda, consiglio, fine ─────────────────────────

func _mostra_tenda(g: int) -> void:
	if tenda == null:
		tenda = ColorRect.new()
		tenda.color = Color(Gioco.INCHIOSTRO, 0.98)
		tenda.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(tenda)
		var v = VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_CENTER)
		v.grow_horizontal = Control.GROW_DIRECTION_BOTH
		v.grow_vertical = Control.GROW_DIRECTION_BOTH
		v.add_theme_constant_override("separation", 24)
		tenda.add_child(v)
		var t = Gioco.titolo("", 44)
		t.name = "T"
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.custom_minimum_size.x = 600
		v.add_child(t)
		var b = Gioco.pulsante("Sono io, mostra le mie carte", func():
			tenda.visible = false
			_sistema_mano()
			_prepara_scelte(), 26)
		v.add_child(b)
	tenda.get_node("VBoxContainer/T").text = "Tocca a %s" % s["giocatori"][g]["nome"]
	tenda.visible = true
	move_child(tenda, get_child_count() - 1)


func _consiglio() -> void:
	if occupato or m.finita(s) or s["attesa"].is_empty() or tipo_posto(int(s["attesa"]["g"])) != "umano":
		return
	messaggio.text = "Consiglio: " + Gioco.ia.consiglio(s)


func _regole() -> void:
	var sez = "turno"
	if not s["attesa"].is_empty():
		sez = SEZIONE_REGOLE.get(str(s["attesa"]["tipo"]), "turno")
	var r = Regolamento.new()
	r.sopra_il_gioco = true
	add_child(r)
	r.apri(sez)


func _chiedi_uscita() -> void:
	salva_automatico()
	if rete != null:
		rete.chiudi_stanza()
	uscita.emit()


func _titolo_partita() -> String:
	var nomi = []
	for g in s["giocatori"]:
		nomi.append(str(g["nome"]))
	return " contro ".join(nomi)


func salva_automatico() -> void:
	if str(opzioni_extra.get("salva", "")) != "" and not m.finita(s):
		Gioco.salva_partita(str(opzioni_extra["salva"]), {"cfg": cfg, "stato": s, "titolo": _titolo_partita(), "stanza": str(opzioni_extra.get("stanza", ""))})


## Il log della partita: configurazione, ogni mossa con le alternative e l'esito. Con lo stesso seme si può rigiocare identica.
func log_partita() -> Dictionary:
	var danni = []
	for d in s["stat"]["danni"]:
		danni.append(int(d))
	return {"gioco": "Unmatched", "formato": 1, "quando": Time.get_datetime_string_from_system(true, true),
		"completo": not _ripresa, "cfg": cfg.duplicate(true), "mosse": registro,
		"esito": {"vincitore": int(s["vincitore"]), "fine": str(s["fine"]), "turni": int(s["turno"]["n"]), "danni": danni}}


func _scarica_log() -> String:
	var nome = "unmatched_log_%s" % Time.get_datetime_string_from_system(true, false).replace(":", "-").replace("T", "_")
	var testo = JSON.stringify(log_partita())
	Contenuti.scrivi_json("user://log/%s.json" % nome, log_partita())
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(testo.to_utf8_buffer(), "%s.json" % nome, "application/json")
		return "Log scaricato: %s.json" % nome
	return "Log salvato in %s" % ProjectSettings.globalize_path("user://log/%s.json" % nome)


func _mostra_fine() -> void:
	if _fine_mostrata:
		return
	_fine_mostrata = true
	# per le prove: `-- logfile=/percorso.json` salva subito il log a fine partita
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("logfile="):
			var f = FileAccess.open(str(a).substr(8), FileAccess.WRITE)
			if f:
				f.store_string(JSON.stringify(log_partita()))
	_carte_comb = []
	scena_carte.queue_redraw()
	_pulsanti([])
	Gioco.suona("vittoria")
	if str(opzioni_extra.get("salva", "")) != "":
		Gioco.cancella_salvataggio(str(opzioni_extra["salva"]))
	var nomi = []
	for g in s["giocatori"]:
		if int(g["squadra"]) == int(s["vincitore"]):
			nomi.append(str(g["nome"]))
	barra.text = "Vittoria di %s" % " e ".join(nomi)
	messaggio.text = "Il duello è finito." if s["fine"] != "stallo" else "Duello troppo lungo: vittoria ai punti."
	var p = PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(p)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	var t = Gioco.titolo("Vittoria!", 52)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var chi = Gioco.etichetta(" e ".join(nomi), 30, Gioco.PERGAMENA, 420)
	chi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(chi)
	var righe = "Turni giocati: %d" % int(s["turno"]["n"])
	for g in s["giocatori"].size():
		righe += "\n%s: %d danni inflitti" % [s["giocatori"][g]["nome"], int(s["stat"]["danni"][g])]
	var st = Gioco.etichetta(righe, 22, Gioco.PERGAMENA_SCURA, 420)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	var hb = HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	v.add_child(hb)
	if rete == null and not opzioni_extra.has("tutorial"):
		hb.add_child(Gioco.pulsante("Rivincita", func():
			var c2 = cfg.duplicate(true)
			c2["seme"] = randi()
			var t2 = Tavolo.new()
			get_parent().add_child(t2)
			t2.uscita.connect(func(): uscita.emit())
			t2.avvia(c2, {}, opzioni_extra)
			visible = false))
	var esito_log = Gioco.etichetta("", 18, Gioco.PERGAMENA_SCURA, 460)
	esito_log.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hb2 = HBoxContainer.new()
	hb2.alignment = BoxContainer.ALIGNMENT_CENTER
	hb2.add_theme_constant_override("separation", 16)
	hb2.add_child(Gioco.pulsante("Scarica il log della partita", func(): esito_log.text = _scarica_log(), 20))
	hb.add_child(Gioco.pulsante("Torna al menu", func(): uscita.emit()))
	v.add_child(hb2)
	v.add_child(esito_log)


# ───────────────────────── plancia di un giocatore ─────────────────────────

class Plancia:
	extends Control
	var tav
	var g := 0

	func _draw() -> void:
		var s = tav.s
		if s.is_empty():
			return
		var gg = s["giocatori"][g]
		var def = tav.m.def_comb(s, g)
		var sq: Color = Gioco.COLORI_SQUADRA[int(gg["squadra"]) % 4]
		var attivo = int(s["turno"]["g"]) == g and not tav.m.finita(s)
		var r = Rect2(Vector2(4, 4), size - Vector2(8, 8))
		draw_rect(r, Color(Gioco.NOTTE, 0.95))
		draw_rect(r, Gioco.ORO if attivo else Color(Gioco.ORO_SCURO, 0.6), false, 3.0 if attivo else 1.5)
		draw_rect(Rect2(r.position, Vector2(6, r.size.y)), sq)
		var orizz = size.y < 130
		var rm = min(size.y * 0.36, 40.0) if orizz else min(size.x * 0.15, 40.0)
		var cm = Vector2(r.position.x + 16 + rm, r.position.y + (size.y / 2 - 4 if orizz else 14 + rm))
		var tx = Gioco.immagine(def, "ritratto")
		if tx != null:
			draw_texture_rect(tx, Rect2(cm - Vector2(rm, rm), Vector2(rm, rm) * 2), false)
		else:
			Disegni.medaglione(self, def, cm, rm, sq)
		var x = cm.x + rm + 12
		var larg = r.end.x - x - 8
		var ft = Gioco.font_titoli
		var fs = 17 if orizz else 20
		while fs > 12 and ft.get_string_size(str(gg["nome"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > larg:
			fs -= 1
		draw_string(ft, Vector2(x, r.position.y + 28), str(gg["nome"]), HORIZONTAL_ALIGNMENT_LEFT, larg, fs, Gioco.ORO if attivo else Gioco.PERGAMENA)
		var y = r.position.y + 36
		if gg["fuori"]:
			draw_string(Gioco.font_corsivo, Vector2(x, y + 22), "Fuori dal duello", HORIZONTAL_ALIGNMENT_LEFT, larg, 20, Gioco.SANGUE)
			return
		# carte in mano e nel mazzo
		draw_string(Gioco.font_testo, Vector2(x, y + 18), "Mano %d" % gg["mano"].size(), HORIZONTAL_ALIGNMENT_LEFT, larg, 19, Gioco.PERGAMENA)
		draw_string(Gioco.font_testo, Vector2(x, y + 40) if not orizz else Vector2(x + 84, y + 18), "Mazzo %d" % gg["mazzo"].size(), HORIZONTAL_ALIGNMENT_LEFT, larg, 19, Gioco.PERGAMENA_SCURA)
		if tav.m._ha_verso(s, g):
			var vv = gg.get("verso", [])
			var nomi_v = []
			for cv in vv:
				nomi_v.append(str(tav.m.def_carta(s, cv).get("nome", "")))
			draw_string(Gioco.font_testo, Vector2(x, y + (62 if not orizz else 40)), "Verso %d/10 sillabe" % tav.m.verso_sillabe(s, g), HORIZONTAL_ALIGNMENT_LEFT, larg, 19, Gioco.ORO)
			y += 22
		if not gg.get("invenzioni", []).is_empty():
			var inv = []
			for ci in gg["invenzioni"]:
				inv.append(str(tav.m.def_carta(s, ci).get("nome", "")))
			draw_string(Gioco.font_testo, Vector2(x, y + (62 if not orizz else 40)), "Invenzioni: " + ", ".join(inv), HORIZONTAL_ALIGNMENT_LEFT, larg, 19, Gioco.ORO)
			y += 22
		if tav.m._ha_calderone(s, g):
			var nm = {"g": "serpente", "r": "artiglio", "v": "pipistrello"}
			var sm = []
			for ch in tav.m._calderone_simboli(s, g):
				sm.append(nm[ch])
			draw_string(Gioco.font_testo, Vector2(x, y + (62 if not orizz else 40)), "Calderone %d%s" % [gg.get("calderone", []).size(), (" (" + ", ".join(sm) + ")") if not sm.is_empty() else ""], HORIZONTAL_ALIGNMENT_LEFT, larg, 19, Gioco.ORO)
			y += 22
		y += 26 if orizz else 48
		if orizz:
			var e = tav.m._eroe(s, g)
			_barra(Vector2(x, y), larg, str(e["nome"]), int(tav.mappa.mostra_pv.get(int(e["id"]), e["pv"])), int(e["pvmax"]), 15)
			return
		y = max(y, cm.y + rm + 14)
		x = r.position.x + 18
		larg = r.size.x - 30
		var riserva = {}
		for p in s["pedine"]:
			if int(p["g"]) != g:
				continue
			if p.get("riserva", false):
				riserva[str(p["nome"])] = int(riserva.get(str(p["nome"]), 0)) + 1
				continue
			_barra(Vector2(x, y), larg, str(p["nome"]), int(tav.mappa.mostra_pv.get(int(p["id"]), p["pv"])), int(p["pvmax"]), 17)
			y += 40
			if y > r.end.y - 30:
				return
		for nome_r in riserva:
			var totale = 0
			for p in s["pedine"]:
				if int(p["g"]) == g and str(p["nome"]) == nome_r and (p.get("riserva", false) or p.get("ricicla", false)):
					totale += 1
			_barra(Vector2(x, y), larg, "%s in riserva" % nome_r, int(riserva[nome_r]), totale, 17)
			y += 40
		# postura e risorse
		var parti = []
		if str(gg.get("postura", "")) != "":
			parti.append("Postura: " + str(gg["postura"]).replace("_", " "))
		for kr in gg.get("ris", {}):
			parti.append("%s %d" % [str(kr).replace("_", " ").capitalize(), int(gg["ris"][kr])])
		if not parti.is_empty() and y < r.end.y - 40:
			y += 4
			draw_string(Gioco.font_testo, Vector2(x, y + 18), "  ·  ".join(parti), HORIZONTAL_ALIGNMENT_LEFT, larg, 18, Gioco.ORO)
			y += 26
		# abilità speciale
		var ab = def.get("abilita", [])
		if not ab.is_empty() and y < r.end.y - 70:
			y += 6
			draw_string(ft, Vector2(x, y + 16), str(ab[0]["nome"]), HORIZONTAL_ALIGNMENT_LEFT, larg, 16, Gioco.ORO)
			draw_multiline_string(Gioco.font_testo, Vector2(x, y + 38), str(ab[0]["testo"]), HORIZONTAL_ALIGNMENT_LEFT, larg, 16, int((r.end.y - y - 30) / 20.0), Gioco.PERGAMENA_SCURA)

	func _barra(o: Vector2, larg: float, nome: String, pv: int, pvmax: int, fs: int) -> void:
		draw_string(Gioco.font_testo, o + Vector2(0, fs), nome, HORIZONTAL_ALIGNMENT_LEFT, larg - 56, fs, Gioco.PERGAMENA if pv > 0 else Color(Gioco.PERGAMENA, 0.4))
		draw_string(Gioco.font_titoli, o + Vector2(larg - 56, fs), "%d/%d" % [pv, pvmax], HORIZONTAL_ALIGNMENT_RIGHT, 56, fs, Gioco.PERGAMENA)
		var rb = Rect2(o + Vector2(0, fs + 6), Vector2(larg, 9))
		draw_rect(rb, Color(0, 0, 0, 0.6))
		var q = float(pv) / float(pvmax)
		draw_rect(Rect2(rb.position, Vector2(rb.size.x * q, rb.size.y)), Gioco.SANGUE.lerp(Gioco.VERDE, q))
		draw_rect(rb, Color(Gioco.ORO_SCURO, 0.8), false, 1.0)
