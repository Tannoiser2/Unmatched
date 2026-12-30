extends SceneTree
## Prove delle abilità degli eroi rese automatiche (strumenti/abilita_automatiche.py).
##   godot --headless --path . -s strumenti/prova_abilita.gd

var m: Motore
var fatte := 0
var fallite := 0


func controlla(nome: String, vero: bool) -> void:
	fatte += 1
	if not vero:
		fallite += 1
		print("  NO  ", nome)


func partita(a: String, b: String, seme: int = 3) -> Dictionary:
	var s = m.nuova_partita({"mappa": "sarpedon", "seme": seme, "giocatori": [{"combattente": a, "nome": "A"}, {"combattente": b, "nome": "B"}]})
	var guardia = 0
	while str(s["attesa"]["tipo"]) == "schiera" and guardia < 60:
		m.applica(s, 0)
		guardia += 1
	return s


func innesca(s: Dictionary, g: int, quando: String, ctx: Dictionary = {}) -> void:
	s["attesa"] = {}
	m._innesca(s, g, quando, ctx)
	m._avanza(s)


func diario_ha(s: Dictionary, parte: String) -> bool:
	for r in s["diario"]:
		if str(r).contains(parte) if not (r is Dictionary) else str(r.get("t", "")).contains(parte):
			return true
	return false


func _init() -> void:
	m = Motore.new(Contenuti.carica())
	var T = "unmatchedt_"

	# Bloody Mary: con esattamente 3 carte in mano guadagna 1 azione, altrimenti no
	var s = partita(T + "bloody_mary", T + "spider_man")
	var g0 = s["giocatori"][0]
	var az = int(s["turno"]["azioni"])
	innesca(s, 0, "inizio_turno")
	controlla("Bloody Mary: con 5 carte niente azione extra", int(s["turno"]["azioni"]) == az)
	while g0["mano"].size() > 3:
		g0["mazzo"].append(g0["mano"].pop_back())
	az = int(s["turno"]["azioni"])
	innesca(s, 0, "inizio_turno")
	controlla("Bloody Mary: con 3 carte guadagna 1 azione", int(s["turno"]["azioni"]) == az + 1)

	# Il Genio: all'inizio del turno propone di scartare 1 carta per guadagnare 1 azione
	s = partita(T + "the_genie", T + "spider_man")
	az = int(s["turno"]["azioni"])
	controlla("Il Genio: propone la scelta facoltativa", str(s["attesa"]["tipo"]) != "azione")
	var guardia = 0
	var mano0 = s["giocatori"][0]["mano"].size()
	while str(s["attesa"]["tipo"]) != "azione" and guardia < 10:
		var op = m.opzioni(s)
		var i = 0
		for k in op.size():
			if str(op[k]["t"]) == "si":
				i = k
		m.applica(s, i)
		guardia += 1
	controlla("Il Genio: scartando guadagna 1 azione e perde 1 carta", int(s["turno"]["azioni"]) == az + 1 and s["giocatori"][0]["mano"].size() == mano0 - 1)

	# Squirrel Girl: all'inizio del primo turno ha già evocato uno scoiattolo accanto a sé
	s = partita(T + "squirrel_girl", T + "spider_man")
	var in_campo = 0
	for p in s["pedine"]:
		if int(p["g"]) == 0 and m.viva(p) and str(p["nodo"]) != "":
			in_campo += 1
	controlla("Squirrel Girl: eroe più 1 scoiattolo in campo", in_campo == 2)

	# Dracula: se non ci sono nemici adiacenti non propone nulla
	s = partita(T + "dracula", T + "spider_man")
	innesca(s, 0, "inizio_turno")
	controlla("Dracula: senza nemici adiacenti nessuna scelta", str(s["attesa"]["tipo"]) == "azione")

	# Luke Cage: subisce 2 danni in meno in combattimento
	s = partita(T + "spider_man", T + "luke_cage", 5)
	var luke = m._eroe(s, 1)
	var ragno = m._eroe(s, 0)
	var vicino = ""
	for n in m.mappa(s)["nodi"]:
		if m.adiacenti(s, str(luke["nodo"]), n) and m.occupante(s, n) < 0:
			vicino = n
			break
	if vicino != "":
		ragno["nodo"] = vicino
		s["attesa"]["opz"] = m._opz_azione(s, 0)
		var pv0 = int(luke["pv"])
		var ia_ok = m.trova(s, {"t": "attacco", "b": int(luke["id"])})
		if ia_ok >= 0:
			m.applica(s, ia_ok)
			guardia = 0
			while not s["comb"].is_empty() and guardia < 20:
				var op = m.opzioni(s)
				var i = 0
				for k in op.size():
					if str(op[k]["t"]) == "nessuna":
						i = k
				m.applica(s, i)
				guardia += 1
			var persi = pv0 - int(luke["pv"])
			controlla("Luke Cage: l'abilità interviene nel combattimento", diario_ha(s, "riduce il danno") or persi == 0)

	# Muhammad Ali: farfalla = attacca da 2 spazi, ape = no; la postura cambia
	s = partita(T + "muhammad_ali", T + "spider_man", 4)
	controlla("Ali comincia in postura farfalla", str(s["giocatori"][0]["postura"]) == "farfalla")
	var ali = m._eroe(s, 0)
	var nem = m._eroe(s, 1)
	var coppia = []
	for n1 in m.mappa(s)["nodi"]:
		for n2 in m.mappa(s)["nodi"]:
			if m.distanza(s, n1, n2) == 2 and coppia.is_empty():
				coppia = [n1, n2]
	if not coppia.is_empty():
		for p in s["pedine"]:
			if str(p["nodo"]) in coppia:
				p["nodo"] = "x_" + str(p["id"])
		ali["nodo"] = coppia[0]
		nem["nodo"] = coppia[1]
		controlla("farfalla: attacca da 2 spazi", m.puo_attaccare(s, ali, nem))
		s["giocatori"][0]["postura"] = "ape"
		controlla("ape: non attacca da 2 spazi", not m.puo_attaccare(s, ali, nem))
	s["giocatori"][0]["postura"] = "farfalla"
	m._op(s, {"op": "postura", "a": "ciclo", "fra": ["farfalla", "ape"]}, {"g": 0, "p": 0})
	controlla("la postura passa a ape", str(s["giocatori"][0]["postura"]) == "ape")
	m._op(s, {"op": "postura", "a": "ciclo", "fra": ["farfalla", "ape"]}, {"g": 0, "p": 0})
	controlla("e torna a farfalla", str(s["giocatori"][0]["postura"]) == "farfalla")

	# Ms. Marvel: attacca da 2 spazi, sempre
	s = partita(T + "ms_marvel", T + "spider_man", 4)
	var mm = m._eroe(s, 0)
	var nm = m._eroe(s, 1)
	var c2 = []
	for n1 in m.mappa(s)["nodi"]:
		for n2 in m.mappa(s)["nodi"]:
			if m.distanza(s, n1, n2) == 2 and c2.is_empty():
				c2 = [n1, n2]
	if not c2.is_empty():
		for p in s["pedine"]:
			if str(p["nodo"]) in c2:
				p["nodo"] = "x_" + str(p["id"])
		mm["nodo"] = c2[0]
		nm["nodo"] = c2[1]
		controlla("Ms. Marvel attacca da 2 spazi", m.puo_attaccare(s, mm, nm))
	# Buffy: passa attraverso i nemici, un altro eroe no
	for chi in ["buffy", "spider_man"]:
		s = partita(T + chi, T + "golden_bat", 4)
		var e0 = m._eroe(s, 0)
		var e1 = m._eroe(s, 1)
		var terna = []
		for n1 in m.mappa(s)["nodi"]:
			for n2 in m.vicini(s, n1):
				for n3 in m.vicini(s, n2):
					if n3 != n1 and terna.is_empty() and n3 not in m.vicini(s, n1):
						terna = [n1, n2, n3]
		if not terna.is_empty():
			for p in s["pedine"]:
				if str(p["nodo"]) in terna:
					p["nodo"] = "x_" + str(p["id"])
			e0["nodo"] = terna[0]
			e1["nodo"] = terna[1]
			var arr = m.raggiungibili(s, int(e0["id"]), 2)
			if chi == "buffy":
				controlla("Buffy passa attraverso il nemico", terna[2] in arr)
			else:
				controlla("un altro eroe non passa attraverso il nemico", not (terna[2] in arr))

	# Carte VIAGGIO di Sinbad: il valore cresce con le altre carte VIAGGIO negli scarti; la 00 le riprende
	s = partita(T + "sinbad", T + "spider_man", 4)
	var gs = s["giocatori"][0]
	var voy = []
	for c in gs["mano"] + gs["mazzo"]:
		if str(m.def_carta(s, c).get("gruppo", "")) == "VOYAGE":
			voy.append(c)
	controlla("Sinbad ha carte VIAGGIO", voy.size() >= 3)
	if voy.size() >= 3:
		for c in voy.slice(0, 3):
			gs["mano"].erase(c)
			gs["mazzo"].erase(c)
			gs["scarti"].append(c)
		var q0 = m._quanto(s, {"n": 1, "per": "gruppo_scarti", "gruppo": "VOYAGE"}, {"g": 0})
		controlla("conta 3 carte VIAGGIO negli scarti", q0 == 3)
		m._op(s, {"op": "recupera", "modo": "tutte", "gruppo": "VOYAGE"}, {"g": 0})
		controlla("le riprende tutte in mano", gs["scarti"].is_empty() and voy.slice(0, 3).all(func(c): return c in gs["mano"]))

	# Guardare la mano avversaria e farne scartare una carta
	s = partita(T + "spider_man", T + "golden_bat", 5)
	s["attesa"] = {}
	var mano_b0 = s["giocatori"][1]["mano"].size()
	m._op(s, {"op": "guarda_mano", "scarta": true}, {"g": 0, "p": 0})
	m._avanza(s)
	controlla("guarda la mano: attesa del giocatore 0", str(s["attesa"].get("tipo", "")) == "guarda" and int(s["attesa"]["g"]) == 0)
	controlla("le opzioni sono carte della mano avversaria", s["attesa"]["opz"].size() > 0 and s["giocatori"][1]["mano"].has(s["attesa"]["opz"][0]["s"]))
	var vis0 = m.vista(s, 0)
	controlla("la vista di chi guarda contiene le carte", vis0["carte"].has(s["attesa"]["opz"][0]["s"]))
	controlla("l'avversario non vede la scelta in corso", not m.vista(s, 1)["attesa"].has("opz"))
	m.applica(s, 0)
	controlla("la carta scelta viene scartata", s["giocatori"][1]["mano"].size() == mano_b0 - 1)

	# Valore BOOST: scarta la prima carta del mazzo e guarisce / confronto dei mazzi
	s = partita(T + "spider_man", T + "golden_bat", 6)
	s["attesa"] = {}
	var mz = s["giocatori"][0]["mazzo"]
	var cima = mz.back()
	var bo = int(m.def_carta(s, cima).get("slancio", 0))
	var eroe0 = m._eroe(s, 0)
	eroe0["pv"] = int(eroe0["pvmax"]) - 5
	var pv_prima = int(eroe0["pv"])
	m._op(s, {"op": "da_boost", "fonte": "mazzo_mio_scarta", "effetto": "cura"}, {"g": 0, "p": int(eroe0["id"]), "avv": int(m._eroe(s, 1)["id"])})
	controlla("scarta la cima del mazzo", not mz.has(cima) and s["giocatori"][0]["scarti"].has(cima))
	controlla("cura pari al valore BOOST", int(eroe0["pv"]) == min(int(eroe0["pvmax"]), pv_prima + bo))
	var d0 = int(m._eroe(s, 1)["pv"])
	var mio_b = int(m.def_carta(s, s["giocatori"][0]["mazzo"].back()).get("slancio", 0))
	var suo_b = int(m.def_carta(s, s["giocatori"][1]["mazzo"].back()).get("slancio", 0))
	m._op(s, {"op": "da_boost", "fonte": "confronto", "effetto": "danno", "n": 3}, {"g": 0, "p": int(eroe0["id"]), "avv": int(m._eroe(s, 1)["id"])})
	m._avanza(s)
	controlla("confronto: danno solo se il mio BOOST è maggiore", (int(m._eroe(s, 1)["pv"]) == d0 - 3) == (mio_b > suo_b))

	# Alice: «Cambia taglia» alterna grande e piccola
	s = partita(T + "alice", T + "golden_bat", 7)
	controlla("Alice comincia grande", str(s["giocatori"][0]["postura"]) == "grande")
	m._op(s, {"op": "postura", "a": "ciclo", "fra": ["grande", "piccola"]}, {"g": 0, "p": 0})
	controlla("cambia taglia: piccola", str(s["giocatori"][0]["postura"]) == "piccola")

	print("== prove delle abilità: %d fatte, %d fallite ==" % [fatte, fallite])
	quit(1 if fallite > 0 else 0)
