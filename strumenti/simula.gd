extends SceneTree
## Simulatore senza grafica: partite fra IA, controlli di coerenza a ogni mossa e statistiche.
## Uso:
##   godot --headless --path . -s strumenti/simula.gd -- partite=1000 livelli=1,1 seme=1 uscita=documenti/statistiche.json
## Opzioni: partite, livelli (uno per posto, 0-3), giocatori (2-4), squadre=1 per il 2 contro 2,
##          combattenti=a,b (fissi) altrimenti a rotazione, mappa=id altrimenti a rotazione, controlli=0 per andare più veloce.

func _init() -> void:
	var arg = {}
	for a in OS.get_cmdline_user_args():
		var kv = a.split("=")
		if kv.size() == 2:
			arg[kv[0]] = kv[1]
	var partite = int(arg.get("partite", "100"))
	var ng = int(arg.get("giocatori", "2"))
	var livelli = []
	var usa_b = []  # "1b" = livello 1 con i pesi alternativi (p_nome=valore): per tarare l'IA
	for x in str(arg.get("livelli", "1,1")).split(","):
		livelli.append(int(x.trim_suffix("b")))
		usa_b.append(x.ends_with("b"))
	while livelli.size() < ng:
		livelli.append(livelli[0])
		usa_b.append(usa_b[0])
	var seme0 = int(arg.get("seme", "1"))
	var controlli = arg.get("controlli", "1") != "0"
	var squadre = arg.get("squadre", "0") == "1"
	var cat = Contenuti.carica()
	var guai = Contenuti.verifica(cat)
	for q in guai:
		print("CONTENUTI: ", q)
	var m = Motore.new(cat)
	var ia = IA.new(m)
	var ia_b = IA.new(m)
	for k2 in arg:
		if str(k2).begins_with("p_") and ia_b.P.has(str(k2).substr(2)):
			ia_b.P[str(k2).substr(2)] = float(arg[k2])
	var ids = []
	for k in cat["combattenti"]:
		if bool(cat["combattenti"][k].get("effetti_completi", false)) or arg.get("tutti", "0") == "1":
			ids.append(k)
	if arg.has("combattenti"):
		ids = Array(str(arg["combattenti"]).split(","))
	var mappe = cat["mappe"].keys()
	if arg.has("mappa"):
		mappe = [arg["mappa"]]
	ids.sort()
	mappe.sort()
	var st = {"partite": 0, "errori": 0, "stalli": 0, "vittorie_primo": 0, "turni": 0, "mosse": 0, "fatica": 0,
		"comb": {}, "scontri": {}, "livello": {}, "azioni": {}, "carte": {}, "carte_vinte": {}, "mappe": {}, "anomalie": [], "durate": []}
	var t0 = Time.get_ticks_msec()
	for k in partite:
		var cfg = {"mappa": mappe[(k / 30) % mappe.size()], "seme": seme0 * 100003 + k, "giocatori": []}
		var coppie = []
		for i1 in ids.size():
			for i2 in range(i1 + 1, ids.size()):
				coppie.append([ids[i1], ids[i2]])
		for j in ng:
			var c = ids[j % ids.size()]
			if not arg.has("combattenti") and not coppie.is_empty():
				if j < 2:
					c = coppie[k % coppie.size()][j]
				else:
					c = ids[(k + j * 2) % ids.size()]
			# chi comincia cambia a ogni partita, così si misura il vantaggio del primo
			cfg["giocatori"].append({"combattente": c, "squadra": (j % 2) if squadre else j, "bot": livelli[j], "ia_b": usa_b[j], "nome": "%s%d" % [c, j]})
		# a metà delle partite i livelli si scambiano fra i combattenti: ognuno li gioca entrambi
		if ng == 2 and (k / 2) % 2 == 1:
			var t1 = cfg["giocatori"][0]["bot"]
			var t2 = cfg["giocatori"][0]["ia_b"]
			cfg["giocatori"][0]["bot"] = cfg["giocatori"][1]["bot"]
			cfg["giocatori"][0]["ia_b"] = cfg["giocatori"][1]["ia_b"]
			cfg["giocatori"][1]["bot"] = t1
			cfg["giocatori"][1]["ia_b"] = t2
		if k % 2 == 1:
			cfg["giocatori"].reverse()
		var s = m.nuova_partita(cfg)
		var mosse = 0
		while not m.finita(s) and mosse < 4000:
			if m.opzioni(s).is_empty():
				st["anomalie"].append("partita %d: nessuna scelta disponibile (%s)" % [k, s["attesa"].get("tipo", "?")])
				s["fine"] = "errore"
				break
			var g = int(s["attesa"]["g"])
			m.applica(s, (ia_b if bool(s["giocatori"][g].get("ia_b", false)) else ia).scegli(s, int(s["giocatori"][g]["bot"])))
			mosse += 1
			if controlli:
				var e = _controlla(m, s)
				if e != "":
					st["anomalie"].append("partita %d mossa %d: %s" % [k, mosse, e])
					s["fine"] = "errore"
					break
		if mosse >= 4000 and not m.finita(s):
			s["fine"] = "errore"
			st["anomalie"].append("partita %d: oltre 4000 mosse" % k)
		_registra(st, s, cfg, mosse)
	st["secondi"] = float(Time.get_ticks_msec() - t0) / 1000.0
	_stampa(st, livelli)
	if arg.has("uscita"):
		var f = FileAccess.open("res://" + str(arg["uscita"]), FileAccess.WRITE)
		st["durate"].sort()
		f.store_string(JSON.stringify(st, " "))
	quit(1 if st["errori"] > 0 else 0)


func _controlla(m: Motore, s: Dictionary) -> String:
	var occupati = {}
	for p in s["pedine"]:
		if int(p["pv"]) < 0 or int(p["pv"]) > int(p["pvmax"]):
			return "punti vita fuori scala per %s" % p["nome"]
		if m.viva(p):
			if occupati.has(p["nodo"]):
				return "due combattenti sullo stesso nodo %s" % p["nodo"]
			if not m.mappa(s)["nodi"].has(p["nodo"]):
				return "nodo inesistente %s" % p["nodo"]
			occupati[p["nodo"]] = true
	var viste = {}
	var tot = 0
	for g in s["giocatori"]:
		for pila in ["mazzo", "mano", "scarti", "verso", "calderone", "invenzioni", "rimosse"]:
			for c in g.get(pila, []):
				if viste.has(c):
					return "carta doppia %s" % c
				viste[c] = true
				tot += 1
	var cb = s["comb"]
	if not cb.is_empty():
		tot += 1 + (1 if str(cb["cd"]) != "" else 0)
	if tot != s["carte"].size():
		return "carte sparite: %d su %d" % [tot, s["carte"].size()]
	if not m.finita(s) and m.opzioni(s).is_empty():
		return "attesa senza scelte"
	if s["fine"] == "errore":
		return "il motore ha segnalato un errore"
	return ""


func _registra(st: Dictionary, s: Dictionary, cfg: Dictionary, mosse: int) -> void:
	st["partite"] += 1
	st["mosse"] += mosse
	st["turni"] += int(s["turno"]["n"])
	st["durate"].append(int(s["turno"]["n"]))
	st["fatica"] += int(s["stat"]["fatica"])
	if s["fine"] == "errore":
		st["errori"] += 1
		return
	if s["fine"] == "stallo":
		st["stalli"] += 1
	var v = int(s["vincitore"])
	if int(s["giocatori"][0]["squadra"]) == v:
		st["vittorie_primo"] += 1
	var mp = st["mappe"].get(cfg["mappa"], {"n": 0, "turni": 0})
	mp["n"] += 1
	mp["turni"] += int(s["turno"]["n"])
	st["mappe"][cfg["mappa"]] = mp
	for j in s["giocatori"].size():
		var gj = s["giocatori"][j]
		var vinto = int(gj["squadra"]) == v
		var c = st["comb"].get(gj["comb"], {"n": 0, "v": 0})
		c["n"] += 1
		c["v"] += 1 if vinto else 0
		st["comb"][gj["comb"]] = c
		var chiave = str(gj["bot"]) + ("b" if bool(gj.get("ia_b", false)) else "")
		var lv = st["livello"].get(chiave, {"n": 0, "v": 0})
		lv["n"] += 1
		lv["v"] += 1 if vinto else 0
		st["livello"][chiave] = lv
		if s["giocatori"].size() == 2:
			var altro = s["giocatori"][1 - j]["comb"]
			var k = "%s>%s" % [gj["comb"], altro]
			var sc = st["scontri"].get(k, {"n": 0, "v": 0})
			sc["n"] += 1
			sc["v"] += 1 if vinto else 0
			st["scontri"][k] = sc
	for k in s["stat"]["azioni"]:
		st["azioni"][k] = int(st["azioni"].get(k, 0)) + int(s["stat"]["azioni"][k])
	for k in s["stat"]["carte"]:
		st["carte"][k] = int(st["carte"].get(k, 0)) + int(s["stat"]["carte"][k])


func _stampa(st: Dictionary, livelli: Array) -> void:
	var n = max(1, st["partite"])
	print("== %d partite in %.1f s (livelli %s) ==" % [st["partite"], st["secondi"], str(livelli)])
	print("errori %d  stalli %d  turni medi %.1f  mosse medie %.1f  carte finite %d volte" % [st["errori"], st["stalli"], float(st["turni"]) / n, float(st["mosse"]) / n, st["fatica"]])
	print("vittorie di chi comincia: %.1f%%" % (100.0 * st["vittorie_primo"] / n))
	var ks = st["comb"].keys()
	ks.sort()
	for k in ks:
		print("  %-10s %5.1f%%  (%d partite)" % [k, 100.0 * st["comb"][k]["v"] / max(1, st["comb"][k]["n"]), st["comb"][k]["n"]])
	for k in st["livello"]:
		print("  livello %s: %5.1f%% (%d)" % [k, 100.0 * st["livello"][k]["v"] / max(1, st["livello"][k]["n"]), st["livello"][k]["n"]])
	print("azioni: ", st["azioni"])
	for a in st["anomalie"].slice(0, 10):
		print("ANOMALIA ", a)
