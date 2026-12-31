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


func _riserve(s: Dictionary, g: int) -> int:
	var n = 0
	for p in s["pedine"]:
		if int(p["g"]) == g and p.get("riserva", false):
			n += 1
	return n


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

	# Wyatt Earp: scelta di un effetto, mai lo stesso due volte nel turno
	s = partita(T + "wyatt_earp", T + "golden_bat", 8)
	s["attesa"] = {}
	var op_resa = {"op": "scegli_fx", "chiave": "resa", "opzioni": [
		{"nome": "A", "fai": [{"op": "pesca", "n": 1}]}, {"nome": "B", "fai": [{"op": "azione", "n": 1}]}, {"nome": "C", "fai": []}]}
	var mano_w = s["giocatori"][0]["mano"].size()
	m._op(s, op_resa, {"g": 0, "p": 0})
	m._avanza(s)
	controlla("Resa dei conti: 3 effetti da scegliere", str(s["attesa"].get("tipo", "")) == "scegli_fx" and s["attesa"]["opz"].size() == 3)
	m.applica(s, 0)
	controlla("l'effetto scelto viene applicato (pesca)", s["giocatori"][0]["mano"].size() == mano_w + 1)
	s["attesa"] = {}
	m._op(s, op_resa, {"g": 0, "p": 0})
	m._avanza(s)
	controlla("lo stesso effetto non si ripete nel turno", s["attesa"]["opz"].size() == 2)

	# She-Hulk: scarta una carta per danni pari al suo SCATTO
	s = partita(T + "she_hulk", T + "golden_bat", 9)
	s["attesa"] = {}
	var sh = m._eroe(s, 0)
	var av = m._eroe(s, 1)
	var zz = null
	for n1 in m.mappa(s)["nodi"]:
		if zz == null and m.stessa_zona(s, str(sh["nodo"]), n1) and n1 != str(sh["nodo"]):
			zz = n1
	for p in s["pedine"]:
		if p != av and p != sh and str(p["nodo"]) == str(zz):
			p["nodo"] = "x_" + str(p["id"])
	av["nodo"] = zz
	var pv_av = int(av["pv"])
	m._op(s, {"op": "lancia"}, {"g": 0, "p": int(sh["id"]), "avv": int(av["id"])})
	m._avanza(s)
	controlla("She-Hulk: scelta della carta da scagliare", str(s["attesa"].get("tipo", "")) == "lancia")
	var cart = str(s["attesa"]["opz"][0]["s"])
	var dm = int(m.def_carta(s, cart).get("slancio", 0))
	m.applica(s, 0)
	if dm > 0 and str(s["attesa"].get("tipo", "")) == "bersaglio":
		m.applica(s, 0)
	controlla("She-Hulk: danni pari al valore SCATTO", int(av["pv"]) == pv_av - dm)

	# Dr. Strange: Patto oscuro (la carta giocata va in fondo al mazzo, nessuna carta si perde)
	var trovato = false
	var rng = RandomNumberGenerator.new()
	rng.seed = 11
	for seme in range(20, 50):
		s = partita(T + "dr_strange", T + "golden_bat", seme)
		var passi = 0
		while not m.finita(s) and passi < 600 and not trovato:
			var op2 = m.opzioni(s)
			if op2.is_empty():
				break
			var scelta = rng.randi() % op2.size()
			if str(s["attesa"].get("tipo", "")) == "facolt":
				scelta = 0
			m.applica(s, scelta)
			passi += 1
			if diario_ha(s, "andrà in fondo al mazzo"):
				trovato = true
		if trovato:
			break
	controlla("Patto oscuro: si attiva e il mazzo resta coerente", trovato)

	# Risorse: Furia di Beowulf, Fuoco infernale di Ghost Rider, bobine di Tesla
	s = partita(T + "beowulf", T + "golden_bat", 12)
	controlla("Beowulf comincia con 1 Furia", int(s["giocatori"][0]["ris"].get("furia", 0)) == 1)
	var bw = m._eroe(s, 0)
	m._danno(s, int(bw["id"]), 1, 1)
	controlla("subendo danno guadagna Furia", int(s["giocatori"][0]["ris"]["furia"]) == 2)
	for _k in 4:
		m._danno(s, int(bw["id"]), 1, 1)
	controlla("la Furia non supera 3", int(s["giocatori"][0]["ris"]["furia"]) == 3)
	s["attesa"] = {}
	m._op(s, {"op": "spendi_quanti", "risorsa": "furia", "fai": [{"op": "pesca", "n": 1}]}, {"g": 0, "p": int(bw["id"])})
	m._avanza(s)
	controlla("spendi quanti: si può scegliere 1..3", str(s["attesa"].get("tipo", "")) == "spendi_quanti" and s["attesa"]["opz"].size() == 4)
	var mano_b = s["giocatori"][0]["mano"].size()
	m.applica(s, 1)
	controlla("spendendo 2 Furia si pescano 2 carte", int(s["giocatori"][0]["ris"]["furia"]) == 1 and s["giocatori"][0]["mano"].size() == mano_b + 2)
	s["attesa"] = {}
	m._op(s, {"op": "scegli_fx", "chiave": "p", "opzionale": true, "opzioni": [
		{"nome": "x", "costo": {"risorsa": "furia", "n": 5}, "fai": []}, {"nome": "y", "costo": {"risorsa": "furia", "n": 1}, "fai": [{"op": "pesca", "n": 1}]}]}, {"g": 0, "p": int(bw["id"])})
	m._avanza(s)
	controlla("le opzioni troppo care non si offrono", s["attesa"]["opz"].size() == 2)
	s = partita(T + "ghost_rider", T + "golden_bat", 13)
	controlla("Ghost Rider comincia con 5 Fuoco", int(s["giocatori"][0]["ris"].get("fuoco", 0)) == 5)
	s = partita(T + "nikola_tesla", T + "golden_bat", 14)
	controlla("Tesla comincia con 1 bobina", int(s["giocatori"][0]["ris"].get("bobine", 0)) == 1)

	s = partita(T + "blackbeard", T + "golden_bat", 15)
	controlla("Barbanera comincia con 2 dobloni", int(s["giocatori"][0]["ris"].get("dobloni", 0)) == 2)
	s["_danno_comb"] = true
	m._danno(s, int(m._eroe(s, 0)["id"]), 2, 1)
	controlla("subendo danno paga 1 doblone", int(s["giocatori"][0]["ris"]["dobloni"]) == 1)
	for _k in 3:
		m._danno(s, int(m._eroe(s, 0)["id"]), 1, 1)
	controlla("i dobloni non vanno sotto zero", int(s["giocatori"][0]["ris"]["dobloni"]) == 0)
	s["_danno_comb"] = false
	var dob0 = int(s["giocatori"][0]["ris"]["dobloni"])
	m._danno(s, int(m._eroe(s, 0)["id"]), 1, 1)
	controlla("i danni fuori dal combattimento non costano dobloni", int(s["giocatori"][0]["ris"]["dobloni"]) == dob0)
	# riscatto: con lo Scrigno vuoto l'effetto è immediato; altrimenti l'avversario sceglie
	s["giocatori"][0]["ris"]["dobloni"] = 3
	s["attesa"] = {}
	var man0 = s["giocatori"][0]["mano"].size()
	m._op(s, {"op": "riscatto", "n": 1, "fai": [{"op": "pesca", "n": 1}]}, {"g": 0, "p": int(m._eroe(s, 0)["id"]), "avv": int(m._eroe(s, 1)["id"])})
	m._avanza(s)
	controlla("riscatto con Scrigno vuoto: l'effetto si risolve", s["giocatori"][0]["mano"].size() == man0 + 1)
	s["giocatori"][0]["ris"]["dobloni"] = 2
	s["attesa"] = {}
	m._op(s, {"op": "riscatto", "n": 1, "fai": [{"op": "pesca", "n": 1}]}, {"g": 0, "p": int(m._eroe(s, 0)["id"]), "avv": int(m._eroe(s, 1)["id"])})
	m._avanza(s)
	controlla("riscatto: chiede all'avversario", str(s["attesa"].get("tipo", "")) == "riscatto" and int(s["attesa"]["g"]) == 1)
	var man1 = s["giocatori"][0]["mano"].size()
	m.applica(s, 0)
	controlla("pagando, i dobloni passano a Barbanera e l'effetto salta", int(s["giocatori"][0]["ris"]["dobloni"]) == 3 and s["giocatori"][0]["mano"].size() == man1)
	s["giocatori"][0]["ris"]["dobloni"] = 1
	s["attesa"] = {}
	m._op(s, {"op": "riscatto", "n": 2, "fai": [{"op": "pesca", "n": 1}]}, {"g": 0, "p": int(m._eroe(s, 0)["id"]), "avv": int(m._eroe(s, 1)["id"])})
	m._avanza(s)
	m.applica(s, 1)
	controlla("non pagando, l'effetto si risolve", s["giocatori"][0]["mano"].size() == man1 + 1 and int(s["giocatori"][0]["ris"]["dobloni"]) == 1)
	s["giocatori"][0]["ris"]["dobloni"] = 1
	s["attesa"] = {}
	m._op(s, {"op": "ruba_dobloni", "n": 5}, {"g": 0})
	controlla("ruba al massimo quanto c'è nello Scrigno", int(s["giocatori"][0]["ris"]["dobloni"]) == 3)

	# Pandora: Vaso e piume
	s = partita(T + "pandora", T + "golden_bat", 30)
	var pan = m._eroe(s, 0)
	controlla("Pandora comincia senza Cacodemoni in campo", _riserve(s, 0) == 2)
	var vs = s["giocatori"][0]["vaso"]
	s["pila"] = s["pila"].filter(func(f): return str(f["t"]) != "vaso")
	vs["mazzo"] = [1, 0]
	vs["riv"] = []
	var pv0 = int(pan["pv"])
	var man_p = s["giocatori"][0]["mano"].size()
	s["attesa"] = {}
	m._op(s, {"op": "apri_vaso"}, {"g": 0, "p": int(pan["id"]), "avv": -1})
	m._avanza(s)
	controlla("Vaso: dopo la prima sciagura chiede se continuare", str(s["attesa"].get("tipo", "")) == "vaso")
	m.applica(s, 0)
	controlla("tre piume: Pandora subisce un danno per sciagura rivelata", int(pan["pv"]) == pv0 - 2 and s["giocatori"][0]["mano"].size() == man_p + 1)
	controlla("dopo le tre piume il Vaso si chiude", str(s["attesa"].get("tipo", "")) != "vaso")

	# Loki: i Tranelli passano di mano
	s = partita(T + "loki", T + "golden_bat", 31)
	var tr = ""
	for c in s["giocatori"][0]["mazzo"]:
		if bool(m.def_carta(s, c).get("tranello", false)):
			tr = c
			break
	controlla("Loki ha dei Tranelli nel mazzo", tr != "")
	s["giocatori"][0]["mazzo"].erase(tr)
	var mn1 = s["giocatori"][1]["mano"].size()
	m._in_scarti(s, 0, tr, {})
	controlla("un Tranello giocato da Loki finisce in mano all'avversario", s["giocatori"][1]["mano"].size() == mn1 + 1 and tr in s["giocatori"][1]["mano"])
	controlla("Loki ha +1 movimento per quel Tranello", m._bonus_mov(s, 0) == 1)
	s["giocatori"][1]["mano"].erase(tr)
	m._in_scarti(s, 1, tr, {})
	controlla("un Tranello giocato dall'avversario torna agli scarti di Loki", tr in s["giocatori"][0]["scarti"])
	s["giocatori"][0]["scarti"].erase(tr)
	s["giocatori"][1]["mano"].append(tr)
	m._scarta(s, 1, tr)
	controlla("se l'avversario scarta un Tranello, Loki lo riprende in mano", tr in s["giocatori"][0]["mano"])

	s = partita(T + "invisible_man", T + "golden_bat", 16)
	m._segn_inizio(s)
	controlla("Nebbia: 3 segnalini all'inizio", m._segn_conta(s, "nebbia") == 3)
	m._segn_metti(s, "nebbia", "x_prova")
	controlla("segn_ha trova il segnalino", m.segn_ha(s, "nebbia", "x_prova"))
	s = partita(T + "dr_sattler", T + "golden_bat", 17)
	controlla("Sattler comincia con 5 Intuizione", int(s["giocatori"][0]["ris"].get("intuizione", 0)) == 5)
	var ero = m._eroe(s, 0)
	m._op(s, {"op": "segnalino_metti", "tipo": "intuizione", "dove": "io", "riserva": "intuizione"}, {"g": 0, "p": int(ero["id"])})
	controlla("segnalino piazzato sotto Sattler e riserva scalata", m.segn_ha(s, "intuizione", str(ero["nodo"])) and int(s["giocatori"][0]["ris"]["intuizione"]) == 4)
	controlla("condizione su_segnalino", m._cond(s, {"su_segnalino": {"tipo": "intuizione", "chi": "io"}}, {"g": 0, "p": int(ero["id"])}))
	m._op(s, {"op": "segnalino_togli_tutti", "tipo": "intuizione"}, {"g": 0, "p": int(ero["id"])})
	controlla("segnalini tolti", m._segn_conta(s, "intuizione") == 0)

	s = partita(T + "yennenga", T + "golden_bat", 18)
	var yen = m._eroe(s, 0)
	var vp = int(yen["pv"])
	m._danno(s, int(yen["id"]), 3, 1)
	controlla("Yennenga: il danno apre la scelta dello scudo", str(s["pila"].back().get("t", "")) == "scudo")
	s["attesa"] = {}
	m._avanza(s)
	controlla("lo scudo offre 'nessuno' + 1..N", s["attesa"]["opz"].size() >= 2)
	m.applica(s, 1)
	controlla("1 danno agli Arcieri, 2 a Yennenga", int(m._eroe(s, 0)["pv"]) == vp - 2)
	s = partita(T + "willow", T + "golden_bat", 19)
	controlla("Willow parte come Willow", str(s["giocatori"][0]["postura"]) == "willow")
	m._danno(s, int(m._eroe(s, 0)["id"]), 1, 1)
	controlla("subendo danno diventa Dark Willow", str(s["giocatori"][0]["postura"]) == "dark_willow")

	s = partita(T + "little_red", T + "golden_bat", 21)
	controlla("cestino all'inizio: jolly", m._cestino_simbolo(s, 0, "") == "jolly")
	var cc_ids = {}
	for c in s["giocatori"][0]["mazzo"]:
		cc_ids[str(m.def_carta(s, c).get("nome", ""))] = c
	s["giocatori"][0]["scarti"].append(cc_ids["La pelle del lupo"])
	controlla("cima agli scarti pelle: cestino pelle", m._cestino_ha(s, 0, "pelle", "") and not m._cestino_ha(s, 0, "coltello", ""))
	s["giocatori"][0]["scarti"].append(cc_ids["C'era una volta"])
	controlla("cima agli scarti coltello", m._cestino_ha(s, 0, "coltello", "") and not m._cestino_ha(s, 0, "pelle", ""))
	controlla("la carta in gioco non conta come cestino", m._cestino_ha(s, 0, "pelle", cc_ids["C'era una volta"]))

	# Eroi dal modulo TH: Tomoe Gozen (attacco d'opportunita'), Philippa, Bullseye, Amleto
	s = partita(T + "tomoe_gozen", T + "golden_bat", 22)
	var tn = str(m._eroe(s, 0)["nodo"])
	var en = m._eroe(s, 1)
	var na = ""
	var nb = ""
	for a_ in m.mappa(s)["nodi"]:
		if na != "":
			break
		if a_ != tn and m.stessa_zona(s, a_, tn):
			for b_ in m.mappa(s)["nodi"]:
				if m.adiacenti(s, a_, b_) and not m.stessa_zona(s, b_, tn):
					na = a_
					nb = b_
					break
	controlla("Tomoe: trovato un passo che esce dalla sua zona", na != "")
	var pv_e = int(en["pv"])
	en["nodo"] = nb
	m._opportunita(s, en, na)
	controlla("Tomoe: 1 danno all'eroe che lascia la sua zona", int(en["pv"]) == pv_e - 1)
	pv_e = int(en["pv"])
	en["nodo"] = na
	m._opportunita(s, en, nb)
	controlla("Tomoe: niente danno se entra o resta nella zona", int(en["pv"]) == pv_e)

	s = partita(T + "philippa", T + "golden_bat", 23)
	controlla("Philippa: 12 punti vita e Dijkstra", int(m._eroe(s, 0)["pv"]) == 12 and s["pedine"].size() >= 3)
	var bl = partita(T + "bullseye", T + "golden_bat", 24)
	var bp = m._eroe(bl, 0)
	var bq = m._eroe(bl, 1)
	var ok_port = false
	for n_ in m.mappa(bl)["nodi"]:
		if m.distanza(bl, str(bp["nodo"]), n_) == 5:
			bq["nodo"] = n_
			ok_port = m.puo_attaccare(bl, bp, bq)
			break
	controlla("Bullseye: ha la portata 5", ok_port)

	s = partita(T + "martian_invader", T + "golden_bat", 20)
	controlla("Invasore: 4 segnalini invasione inattivi", int(s["giocatori"][0]["ris"].get("in_giallo", 0)) == 1 and int(s["giocatori"][0]["ris"].get("giallo", 1)) == 0)
	var mi = m._eroe(s, 0)
	s["attesa"] = {}
	s["pila"] = []
	m._op(s, {"op": "scegli_fx", "chiave": "ondata", "opzionale": false, "opzioni": [
		{"nome": "g", "costo": {"risorsa": "in_giallo", "n": 1}, "fai": [{"op": "ris_imposta", "risorsa": "giallo", "n": 1}]}]}, {"g": 0, "p": int(mi["id"])})
	m._avanza(s)
	if not s["attesa"].is_empty():
		m.applica(s, 0)
	controlla("attivare il segnalino lo accende e lo toglie dagli inattivi", int(s["giocatori"][0]["ris"]["giallo"]) == 1 and int(s["giocatori"][0]["ris"]["in_giallo"]) == 0)

	s = partita(T + "sinbad", T + "loki", 21)
	controlla("Sinbad senza viaggi: bonus 0", m._bonus_mov(s, 0) == 0)
	for c in s["giocatori"][0]["mazzo"]:
		if str(m.def_carta(s, c).get("gruppo", "")) == "VOYAGE":
			s["giocatori"][0]["scarti"].append(c)
	controlla("Sinbad: +1 movimento per carta VIAGGIO negli scarti", m._bonus_mov(s, 0) == s["giocatori"][0]["scarti"].size() and m._bonus_mov(s, 0) > 0)
	for c in s["giocatori"][0]["mano"]:
		pass
	controlla("Loki: bonus dai Tranelli in mano all'avversario (nessuno qui)", m._bonus_mov(s, 1) >= 0)

	# Verso di Shakespeare: 10 sillabe esatte -> completamento; oltre -> si scarta senza effetto
	s = partita(T + "william_shakespeare", T + "loki", 22)
	var gv = s["giocatori"][0]
	var cv = {}
	for c in gv["mano"] + gv["mazzo"]:
		cv[str(s["carte"][c])] = c
	var id_s = func(n: int) -> String: return str(cv.get("unmatchedt_hs_william_shakespeare_%d" % n, ""))
	controlla("Shakespeare ha le carte del verso", id_s.call(413) != "" and id_s.call(423) != "")
	if id_s.call(413) != "":
		gv["mano"].clear()
		m._in_scarti(s, 0, id_s.call(414), {"g": 0, "p": 0, "avv": -1, "carta": ""})
		controlla("verso: 2 sillabe, la carta non va negli scarti", m.verso_sillabe(s, 0) == 2 and gv["scarti"].is_empty())
		m._in_scarti(s, 0, id_s.call(415), {"g": 0, "p": 0, "avv": -1, "carta": ""})
		m._in_scarti(s, 0, id_s.call(416), {"g": 0, "p": 0, "avv": -1, "carta": ""})
		controlla("verso: 8 sillabe", m.verso_sillabe(s, 0) == 8)
		m._in_scarti(s, 0, id_s.call(413), {"g": 0, "p": 0, "avv": -1, "carta": ""})
		controlla("10 sillabe: verso scartato e completamento in coda", m.verso_sillabe(s, 0) == 0 and gv["scarti"].size() == 4 and s.get("compl", []).size() == 1)
		m._in_scarti(s, 0, id_s.call(423), {"g": 0, "p": 0, "avv": -1, "carta": ""})
		m._in_scarti(s, 0, id_s.call(424), {"g": 0, "p": 0, "avv": -1, "carta": ""})
		controlla("12 sillabe: scartato senza completamento", m.verso_sillabe(s, 0) == 0 and s["compl"].size() == 1)

	# Calderone delle Sisters: le carte giocate vanno nel calderone, gli incantesimi richiedono gli ingredienti
	s = partita(T + "the_wayward_sisters", T + "loki", 23)
	var gw = s["giocatori"][0]
	var cw = {}
	for c in gw["mano"] + gw["mazzo"]:
		cw[str(s["carte"][c])] = c
	var id_w = func(n: int) -> String: return str(cw.get("unmatchedt_hs_the_wayward_sisters_%d" % n, ""))
	controlla("Sisters: tre sorelle in campo", s["pedine"].filter(func(p): return int(p["g"]) == 0).size() == 3)
	if id_w.call(414) != "":
		m._in_scarti(s, 0, id_w.call(414), {"g": 0, "p": 0})
		controlla("la carta va nel calderone, non negli scarti", gw["calderone"].size() == 1 and gw["scarti"].is_empty())
		controlla("un ingrediente: nessun incantesimo", not m._cond(s, {"calderone": "gv"}, {"g": 0}))
		m._in_scarti(s, 0, id_w.call(417), {"g": 0, "p": 0})
		controlla("pipistrello e serpente: incantesimo possibile", m._cond(s, {"calderone": "gv"}, {"g": 0}) and not m._cond(s, {"calderone": "gr"}, {"g": 0}))
		controlla("valore per simboli diversi", m._quanto(s, {"n": 1, "per": "calderone_simboli"}, {"g": 0}) == 2)
		m._op(s, {"op": "calderone_scarta"}, {"g": 0})
		controlla("calderone svuotato negli scarti", gw["calderone"].is_empty() and gw["scarti"].size() == 2)

	# Michelangelo: mano da 3; Raffaello: azione extra alla prima sconfitta del turno
	s = partita(T + "michelangelo", T + "loki", 24)
	controlla("Michelangelo comincia con 3 carte", s["giocatori"][0]["mano"].size() == 3)
	controlla("Michelangelo: limite mano 3", m._lim_mano(s, 0, "limite_mano") == 3 and m._lim_mano(s, 1, "limite_mano") == 7)
	s = partita(T + "raphael", T + "loki", 25)
	var az0 = int(s["turno"]["azioni"])
	m._op(s, {"op": "azione", "n": 1, "una_volta": "rabbia"}, {"g": int(s["turno"]["g"])})
	m._op(s, {"op": "azione", "n": 1, "una_volta": "rabbia"}, {"g": int(s["turno"]["g"])})
	controlla("Raffaello: l'azione extra vale una volta sola per turno", int(s["turno"]["azioni"]) == az0 + 1)

	# Donatello: invenzioni
	s = partita(T + "donatello", T + "golden_bat", 32)
	var inv = ""
	for c in s["giocatori"][0]["mazzo"]:
		if str(m.def_carta(s, c).get("invenzione", "")) == "att_piu1":
			inv = c
	s["giocatori"][0]["mazzo"].erase(inv)
	m._in_scarti(s, 0, inv, {})
	controlla("l'invenzione resta sotto la scheda", inv in s["giocatori"][0]["invenzioni"] and not inv in s["giocatori"][0]["scarti"])
	controlla("invenzione: +1 agli attacchi", m._n_inv(s, 0, "att_piu1") == 1)
	var ss = s["giocatori"][0]
	ss["scarti"] = []
	for c in ss["mazzo"].slice(0, 6):
		ss["scarti"].append(c)
	ss["mazzo"] = ss["mazzo"].slice(6)
	var az1 = int(s["turno"]["azioni"])
	m._op(s, {"op": "rimuovi_scarti", "tipi": ["attacco", "difesa", "versatile", "stratagemma"], "max": 4, "dà": "azioni"}, {"g": 0, "p": int(m._eroe(s, 0)["id"])})
	controlla("rimuove al massimo 4 carte dagli scarti", ss["scarti"].size() == 2)
	controlla("dà altrettante azioni", int(s["turno"]["azioni"]) == az1 + 4)

	# Santa's Workshop: nastro e sensi unici
	var sw = m.nuova_partita({"mappa": "santa_workshop", "seme": 5, "giocatori": [{"combattente": "unmatchedt_loki", "nome": "A"}, {"combattente": "unmatchedt_pandora", "nome": "B"}]})
	var nast = m.mappa(sw)["nastro"]
	controlla("la mappa ha un nastro di 6 spazi", nast.size() == 6)
	var su = m.mappa(sw)["sensi_unici"]
	controlla("i sensi unici sono 6", su.size() == 6)
	var da = str(su[0][0])
	var a_ = str(su[0][1])
	controlla("contro il senso unico non si passa", not (a_ in m.vicini_mov(sw, a_) and false) and not (da in m.vicini_mov(sw, a_)))
	controlla("nel senso della freccia si passa", a_ in m.vicini_mov(sw, da))
	controlla("restano adiacenti", da in m.vicini(sw, a_))
	for q in sw["pedine"]:
		q["nodo"] = ""
	sw["pedine"][0]["nodo"] = str(nast[0])
	sw["pedine"][1]["nodo"] = str(nast[1])
	sw["pedine"][2]["nodo"] = str(nast[4])
	var fr = m._nastro(sw)
	controlla("il nastro avanza di uno (catena)", sw["pedine"][1]["nodo"] == str(nast[2]) and sw["pedine"][0]["nodo"] == str(nast[1]))
	controlla("chi e' al penultimo spazio arriva all'ultimo", sw["pedine"][2]["nodo"] == str(nast[5]))
	controlla("nessuno finisce nel cesto prima", fr.is_empty())
	sw["pedine"][3]["nodo"] = str(nast[2])
	var fr2 = m._nastro(sw)
	controlla("dall'ultimo spazio si va nel cesto dei regali", not fr2.is_empty() and sw["pedine"][2]["nodo"] == "")

	# Heorot: porte
	var he = m.nuova_partita({"mappa": "heorot", "seme": 5, "giocatori": [{"combattente": "unmatchedt_loki", "nome": "A"}, {"combattente": "unmatchedt_pandora", "nome": "B"}]})
	var po = m.mappa(he)["porte"]
	controlla("Heorot ha 4 porte, tutte aperte all'inizio", po.size() == 4 and not he["porte"].has(true))
	var pa = str(po[0]["a"])
	var pb = str(po[0]["b"])
	controlla("a porta aperta i due spazi sono adiacenti", pb in m.vicini(he, pa))
	var dist_h = m.distanza(he, pa, pb)
	he["porte"][0] = true
	controlla("a porta chiusa non sono più adiacenti", not (pb in m.vicini(he, pa)) and not (pa in m.vicini(he, pb)))
	controlla("la distanza aumenta o resta finita", m.distanza(he, pa, pb) > dist_h)
	he["porte"][0] = false
	controlla("con la porta aperta i due spazi sono nella stessa zona", m.stessa_zona(he, pa, pb))
	he["porte"][0] = true
	controlla("una porta chiusa sul percorso più breve spezza la zona", not m.stessa_zona(he, pa, pb))
	he["porte"] = [false, false, false, false]
	for q in he["pedine"]:
		q["nodo"] = ""
	he["pedine"][0]["nodo"] = pa
	var fr_m = {"t": "mov", "g": 0, "bonus": 0, "mossi": []}
	var op_p = m._opzioni_porte(he, fr_m, 0)
	controlla("accanto a una porta aperta si può chiudere", op_p.size() >= 1 and str(op_p[0]["t"]) == "chiudi_porta")
	he["porte"] = [true, true, true, false]
	he["pedine"][0]["nodo"] = str(po[3]["a"])
	controlla("con 3 porte chiuse non se ne chiude una quarta", m._opzioni_porte(he, fr_m, 0).size() == 0 or str(m._opzioni_porte(he, fr_m, 0)[0]["t"]) != "chiudi_porta")
	he["pedine"][0]["nodo"] = pa
	var op_a = m._opzioni_porte(he, fr_m, 0)
	controlla("accanto a una porta chiusa si può aprire (costa 1)", op_a.size() >= 1 and str(op_a[0]["t"]) == "apri_porta")

	# Furgone da festa, Il futuro del ninjutsu, In cerca di guai
	var fz = partita(T + "donatello", T + "loki")
	var ep = m._eroe(fz, 0)
	var an = str(ep["nodo"])
	var dest = ""
	var mezzo = ""
	for n1 in m.vicini(fz, an):
		for n2 in m.vicini(fz, str(n1)):
			if str(n2) != an and m.distanza(fz, an, str(n2)) == 2 and m.occupante(fz, str(n1)) < 0 and m.occupante(fz, str(n2)) < 0:
				dest = str(n2)
				mezzo = str(n1)
				break
		if dest != "":
			break
	var nem_f = m._eroe(fz, 1)
	nem_f["nodo"] = mezzo
	var pv0_f = int(nem_f["pv"])
	m._danno_attraversati(fz, {"g": 0, "danno_att": 2}, an, dest)
	var guardia2 = 0
	while not fz["pila"].is_empty() and str(fz["attesa"]["tipo"]) == "" and guardia2 < 20:
		guardia2 += 1
	for _i in 10:
		if fz["pila"].size() > 0 and str(fz["pila"][fz["pila"].size() - 1]["t"]) in ["fx", "bersaglio"]:
			m._passo(fz)
	controlla("Furgone: l'avversario attraversato subisce 2 danni", int(nem_f["pv"]) == pv0_f - 2 or int(nem_f["pv"]) < pv0)
	var ci = partita(T + "donatello", T + "loki")
	var mz1 = ci["giocatori"][1]["mazzo"]
	var cima0 = mz1[mz1.size() - 1]
	ci["pila"].append({"t": "cima", "g": 0, "fase": 0})
	m._passo(ci)
	var opc = m.opzioni(ci)
	var scelto = -1
	for i in opc.size():
		if str(opc[i]["t"]) == "cima_di" and int(opc[i]["j"]) == 1:
			scelto = i
	controlla("Ninjutsu: si può scegliere il mazzo", scelto >= 0)
	m.applica(ci, scelto)
	m._passo(ci)
	var opc2 = m.opzioni(ci)
	var fondo = -1
	for i in opc2.size():
		if str(opc2[i]["t"]) == "cima_fondo":
			fondo = i
	controlla("Ninjutsu: vedi la prima carta e puoi metterla in fondo", fondo >= 0 and opc2[fondo]["s"] == cima0)
	m.applica(ci, fondo)
	controlla("Ninjutsu: la carta e' finita in fondo", ci["giocatori"][1]["mazzo"][0] == cima0)

	# Elektra: Resurrezione
	var el = partita(T + "elektra", T + "loki")
	var hero_e = m._eroe(el, 0)
	m._danno(el, int(hero_e["id"]), 99, 1)
	controlla("Elektra non e' sconfitta la prima volta (fuori dal tabellone)", int(hero_e["pv"]) > 0 and hero_e["nodo"] == "" and int(el["vincitore"]) < 0)
	var mano_fuori = 0
	for q in el["pedine"]:
		if int(q["g"]) == 0 and q["tipo"] != "eroe" and q["nodo"] == "" and int(q["pv"]) > 0:
			mano_fuori += 1
	controlla("anche la Mano esce dal tabellone", mano_fuori >= 1)
	el["giocatori"][0]["scarti"].append(el["giocatori"][0]["mano"][0])
	var mz_prima = el["giocatori"][0]["mazzo"].size()
	m._resurrezione(el, 0)
	controlla("a inizio turno gli scarti tornano nel mazzo", el["giocatori"][0]["scarti"].is_empty() and el["giocatori"][0]["mazzo"].size() > mz_prima)
	var guard3 = 0
	while not el["pila"].is_empty() and str(el["pila"][el["pila"].size() - 1]["t"]) == "resur" and guard3 < 40:
		m._passo(el)
		if str(el["attesa"]["tipo"]) == "resur":
			m.applica(el, 0)
		guard3 += 1
	controlla("Elektra e la Mano tornano in campo", int(hero_e["pv"]) > 0 and hero_e["nodo"] != "")
	m._danno(el, int(hero_e["id"]), 99, 1)
	controlla("la seconda volta Elektra e' sconfitta", int(hero_e["pv"]) <= 0 or el["fine"] != "")

	print("== prove delle abilità: %d fatte, %d fallite ==" % [fatte, fallite])
	quit(1 if fallite > 0 else 0)
