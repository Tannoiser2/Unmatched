extends SceneTree
## Prove di evocazione, riserva e conteggio dei gregari.
##   godot --headless --path . -s strumenti/prova_evocazione.gd

var m: Motore
var fatte := 0
var fallite := 0


func controlla(nome: String, vero: bool) -> void:
	fatte += 1
	if not vero:
		fallite += 1
		print("  NO  ", nome)


func viv(s: Dictionary, g: int) -> int:
	return m._gregari_vivi(s, g)


func riserva(s: Dictionary, g: int) -> int:
	var n = 0
	for p in s["pedine"]:
		if int(p["g"]) == g and p.get("riserva", false):
			n += 1
	return n


func piazza(s: Dictionary, pid: int, nodo: String) -> void:
	var occ = m.occupante(s, nodo)
	if occ >= 0 and occ != pid:
		return
	s["pedine"][pid]["nodo"] = nodo


func mano(s: Dictionary, g: int, carte: Array) -> void:
	var gg = s["giocatori"][g]
	gg["mazzo"].append_array(gg["mano"])
	gg["mano"] = []
	for d in carte:
		for c in gg["mazzo"]:
			if s["carte"][c] == d:
				gg["mazzo"].erase(c)
				gg["mano"].append(c)
				break
	if str(s["attesa"].get("tipo", "")) == "azione":
		s["attesa"]["opz"] = m._opz_azione(s, int(s["attesa"]["g"]))


func scegli_nodo(s: Dictionary, nodo: String) -> bool:
	for i in m.opzioni(s).size():
		var o = m.opzioni(s)[i]
		if o["t"] == "schiera" and o["n"] == nodo:
			return m.applica(s, i)
	return false


func _init() -> void:
	var cat = Contenuti.carica()
	Contenuti.fondi(cat, Contenuti.leggi_json("res://strumenti/prove_dati/espansione.json"))
	m = Motore.new(cat)
	var s = m.nuova_partita({"mappa": "fucina", "seme": 4, "giocatori": [{"combattente": "domatrice", "nome": "A"}, {"combattente": "brunilde", "nome": "B"}]})
	# preparazione: l'eroe si schiera; i ghiri restano in riserva
	var guardia = 0
	while str(s["attesa"]["tipo"]) == "schiera" and guardia < 10:
		m.applica(s, 0)
		guardia += 1
	controlla("all'inizio nessun ghiro in campo, tutti in riserva meno quello del primo turno", riserva(s, 0) == 7 and viv(s, 0) == 1)
	controlla("il ghiro evocato è adiacente all'eroe", m.adiacenti(s, m._eroe(s, 0)["nodo"], s["pedine"][[1, 2, 3, 4, 5, 6, 7, 8].filter(func(i): return s["pedine"][i]["nodo"] != "")[0]]["nodo"]))
	controlla("la partita ora aspetta un'azione", str(s["attesa"]["tipo"]) == "azione")

	var h = int(m._eroe(s, 0)["id"])
	piazza(s, h, "f12")
	# evocare con una carta: due ghiri in qualsiasi spazio
	mano(s, 0, ["gh_nidiata"])
	var v0 = viv(s, 0)
	controlla("la nidiata si può giocare", m.trova(s, {"t": "strat", "def": "gh_nidiata"}) >= 0)
	m.applica(s, m.trova(s, {"t": "strat", "def": "gh_nidiata"}))
	controlla("chiede dove mettere il primo ghiro", str(s["attesa"]["tipo"]) == "schiera")
	var liberi = []
	for n in m.mappa(s)["nodi"]:
		if m.occupante(s, n) < 0:
			liberi.append(n)
	scegli_nodo(s, liberi[0])
	controlla("chiede dove mettere il secondo", str(s["attesa"]["tipo"]) == "schiera")
	var nodi_opz = []
	for o in m.opzioni(s):
		nodi_opz.append(o["n"])
	controlla("il primo spazio non è più offerto", not (liberi[0] in nodi_opz))
	scegli_nodo(s, liberi[1])
	controlla("ora i ghiri in campo sono due in più", viv(s, 0) == v0 + 2 and riserva(s, 0) == 7 - 2)

	# un ghiro sconfitto torna in riserva
	var gid = -1
	for p in s["pedine"]:
		if int(p["g"]) == 0 and p["tipo"] == "gregario" and m.viva(p):
			gid = int(p["id"])
			break
	var r0 = riserva(s, 0)
	m._danno(s, gid, 5, 1)
	controlla("il ghiro sconfitto torna in riserva", riserva(s, 0) == r0 + 1 and not m.viva(s["pedine"][gid]))
	controlla("tornato in riserva ha di nuovo il suo punto vita", int(s["pedine"][gid]["pv"]) == 1)

	# conteggi: ghiri adiacenti al nemico
	var nem = int(m._eroe(s, 1)["id"])
	piazza(s, nem, "f22")
	piazza(s, h, "f00")
	for p in s["pedine"]:
		if int(p["g"]) == 1 and p["tipo"] == "gregario":
			p["nodo"] = "f33"  # il gregario nemico non deve occupare uno spazio accanto al bersaglio
	for p in s["pedine"]:
		if int(p["g"]) == 0 and p["tipo"] == "gregario":
			p["nodo"] = ""
	var vic = m.vicini(s, "f22")
	var k = 0
	for p in s["pedine"]:
		if int(p["g"]) == 0 and p["tipo"] == "gregario" and k < 4 and k < vic.size() and m.occupante(s, vic[k]) < 0:
			p["nodo"] = vic[k]
			p["riserva"] = false
			k += 1
	controlla("quattro ghiri accanto al nemico", m._gregari_adiacenti(s, 0, "f22") == 4)
	controlla("il nemico è accerchiato", m._accerchiati(s, 0, 4) == [nem])
	controlla("con tre non lo è", m._accerchiati(s, 0, 5).is_empty())

	# l'orda: 2 danni a un nemico accerchiato
	var pv = int(s["pedine"][nem]["pv"])
	mano(s, 0, ["gh_orda"])
	m.applica(s, m.trova(s, {"t": "strat", "def": "gh_orda"}))
	while m.opzioni(s).size() > 0 and str(s["attesa"]["tipo"]) == "bersaglio":
		m.applica(s, 0)
	controlla("l'orda colpisce il nemico accerchiato", int(s["pedine"][nem]["pv"]) == pv - 2)

	# assalto: +1 per ogni ghiro adiacente
	s["turno"]["g"] = 0
	s["turno"]["azioni"] = 2
	s["attesa"]["g"] = 0
	for p in s["pedine"]:
		if p["nodo"] == "f21":
			p["nodo"] = ""
			p["riserva"] = true
	s["pedine"][h]["nodo"] = "f21"
	controlla("l'eroe è adiacente al nemico", m.adiacenti(s, "f21", "f22"))
	mano(s, 0, ["gh_assalto"])
	mano(s, 1, [])
	var pv2 = int(s["pedine"][nem]["pv"])
	m.applica(s, m.trova(s, {"t": "attacco", "def": "gh_assalto", "b": nem}))
	if str(s["attesa"]["tipo"]) == "difesa":
		m.applica(s, m.trova(s, {"t": "nessuna"}))
	controlla("l'assalto vale 1 + ghiri adiacenti (3)", int(s["pedine"][nem]["pv"]) == pv2 - 4)

	# salvataggio e ripresa con ghiri in riserva
	var testo = JSON.stringify(s)
	var s2 = Motore.normalizza(JSON.parse_string(testo))
	controlla("lo stato con la riserva si salva identico", JSON.stringify(s2) == testo)

	# partite complete a tutti i livelli, senza errori
	var ia = IA.new(m)
	var ok = true
	for seme in 12:
		var t = m.nuova_partita({"mappa": "fucina" if seme % 2 == 0 else "ponte", "seme": seme + 50,
			"giocatori": [{"combattente": "domatrice", "nome": "A"}, {"combattente": ["brunilde", "corvo", "vesper"][seme % 3], "nome": "B"}]})
		var g2 = 0
		while not m.finita(t) and g2 < 6000:
			m.applica(t, ia.scegli(t, seme % 4))
			g2 += 1
		if not m.finita(t) or t["fine"] == "errore":
			ok = false
			print("  partita ", seme, " non conclusa: ", t["fine"], " dopo ", g2)
	controlla("12 partite con evocazione arrivano in fondo", ok)

	print("== prove di evocazione: %d fatte, %d fallite ==" % [fatte, fallite])
	quit(1 if fallite > 0 else 0)
