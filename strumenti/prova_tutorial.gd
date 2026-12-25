extends SceneTree
## Percorre da solo tutte le lezioni del tutorial sul motore vero, seguendo i passi «fai»
## e il copione dell'avversario: verifica che ogni mossa richiesta sia davvero disponibile.
##   godot --headless --path . -s strumenti/prova_tutorial.gd
func _init() -> void:
	var cat = Contenuti.carica()
	var m = Motore.new(cat)
	var ia = IA.new(m)
	var guai = 0
	var T = load("res://ui/tutorial.gd")
	for li in T.LEZIONI.size():
		var lez = T.LEZIONI[li]
		if lez.get("libera", false):
			continue
		var giocatori = [{"combattente": lez["io"], "nome": "Tu"}, {"combattente": lez["avv"], "nome": "Avv", "bot": 0}]
		var io = 0
		if str(lez.get("primo", "io")) == "avv":
			giocatori.reverse()
			io = 1
		var s = m.nuova_partita({"mappa": lez["mappa"], "seme": int(lez["seme"]), "giocatori": giocatori})
		if lez.get("schiera", false):
			while str(s["attesa"]["tipo"]) == "schiera":
				m.applica(s, 0)
		# stessa preparazione della lezione vera
		for lato in [["mano", io], ["mano_avv", 1 - io]]:
			if lez.has(lato[0]):
				var g = s["giocatori"][int(lato[1])]
				g["mazzo"].append_array(g["mano"])
				g["mano"] = []
				for d in lez[lato[0]]:
					for c in g["mazzo"]:
						if s["carte"][c] == d:
							g["mazzo"].erase(c)
							g["mano"].append(c)
							break
		if lez.has("posizioni"):
			for p in s["pedine"]:
				if p["tipo"] == "eroe":
					var n = str(lez["posizioni"]["io" if int(p["g"]) == io else "avv"])
					var occ = m.occupante(s, n)
					if occ >= 0 and occ != int(p["id"]):
						s["pedine"][occ]["nodo"] = p["nodo"]
					p["nodo"] = n
		if str(s["attesa"]["tipo"]) == "azione":
			s["attesa"]["opz"] = m._opz_azione(s, int(s["attesa"]["g"]))
		var risposte = lez.get("risposte", []).duplicate(true)
		var mosse = lez.get("mosse_avv", []).duplicate(true)
		var ok = true
		for passo in lez["passi"]:
			if not passo.has("fai"):
				continue
			var giri = 0
			while not m.finita(s) and int(s["attesa"]["g"]) != io and giri < 20:
				giri += 1
				var copione = risposte if str(s["attesa"]["tipo"]) == "difesa" else mosse
				var i = -1
				if not copione.is_empty():
					i = m.trova(s, copione[0])
					if i >= 0:
						copione.pop_front()
				if i < 0:
					i = ia._rapida(m.determinizza(s, int(s["attesa"]["g"]), 1))
				m.applica(s, i)
			var k = m.trova(s, passo["fai"])
			if k < 0:
				if passo.get("facoltativo", false):
					continue
				print("  NO  lezione %d: non trovo la mossa %s (attesa: %s)" % [li + 1, str(passo["fai"]), str(s["attesa"].get("tipo", "fine"))])
				ok = false
				guai += 1
				break
			m.applica(s, k)
			# scelte di contorno che il giocatore fa toccando l'arena
			giri = 0
			while not m.finita(s) and int(s["attesa"]["g"]) == io and str(s["attesa"]["tipo"]) in ["sposta_fx"] and giri < 5:
				m.applica(s, 0)
				giri += 1
		if ok:
			print("  ok  ", lez["titolo"], "  | eroi: ", m._eroe(s, io)["pv"], " / ", m._eroe(s, 1 - io)["pv"])
	print("== prove del tutorial: %d lezioni con problemi ==" % guai)
	quit(1 if guai > 0 else 0)
