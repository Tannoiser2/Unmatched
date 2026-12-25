extends SceneTree
## Prove automatiche delle singole meccaniche del motore.
##   godot --headless --path . -s strumenti/prova_motore.gd

var m: Motore
var fatte := 0
var fallite := 0


func controlla(nome: String, vero: bool) -> void:
	fatte += 1
	if not vero:
		fallite += 1
		print("  NO  ", nome)


func partita(a: String, b: String, mappa: String = "fucina", seme: int = 3) -> Dictionary:
	var s = m.nuova_partita({"mappa": mappa, "seme": seme, "giocatori": [{"combattente": a, "nome": "A"}, {"combattente": b, "nome": "B"}]})
	while str(s["attesa"]["tipo"]) == "schiera":
		m.applica(s, 0)
	return s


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
	rifai(s)


func metti(s: Dictionary, pid: int, nodo: String) -> void:
	var occ = m.occupante(s, nodo)
	if occ >= 0 and occ != pid:
		s["pedine"][occ]["nodo"] = s["pedine"][pid]["nodo"]
	s["pedine"][pid]["nodo"] = nodo
	rifai(s)


func rifai(s: Dictionary) -> void:
	if str(s["attesa"].get("tipo", "")) == "azione":
		s["attesa"]["opz"] = m._opz_azione(s, int(s["attesa"]["g"]))


func fai(s: Dictionary, filtro: Dictionary) -> bool:
	var i = m.trova(s, filtro)
	if i < 0:
		return false
	return m.applica(s, i)


func eroe(s: Dictionary, g: int) -> Dictionary:
	return m._eroe(s, g)


func _init() -> void:
	var cat = Contenuti.carica()
	m = Motore.new(cat)
	controlla("i contenuti di base sono coerenti", Contenuti.verifica(cat).is_empty())
	for id in cat["combattenti"]:
		if str(cat["combattenti"][id].get("esp", "base")) != "base":
			continue  # le espansioni importate hanno i mazzi che hanno
		var n = 0
		for v in cat["combattenti"][id]["mazzo"]:
			n += int(v["n"])
		controlla("mazzo da 30 per " + id, n == 30)

	# preparazione
	var s = partita("brunilde", "corvo")
	controlla("mano iniziale di 5", s["giocatori"][0]["mano"].size() == 5 and s["giocatori"][1]["mano"].size() == 5)
	controlla("mazzo a 25", s["giocatori"][0]["mazzo"].size() == 25)
	controlla("comincia il primo con 2 azioni", int(s["attesa"]["g"]) == 0 and int(s["turno"]["azioni"]) == 2)
	controlla("il gregario è nella zona dell'eroe", m.stessa_zona(s, s["pedine"][1]["nodo"], s["pedine"][0]["nodo"]))
	controlla("scelta inesistente rifiutata", not m.applica(s, 999) and not m.applica(s, -1))

	# movimento
	metti(s, 0, "f00")
	metti(s, 1, "f01")
	metti(s, 2, "f02")
	var rag = m.raggiungibili(s, 0, 2)
	controlla("si attraversa l'alleato ma non ci si ferma sopra", not ("f01" in rag))
	controlla("non si attraversa il nemico", not ("f03" in m.raggiungibili(s, 1, 2)))
	controlla("passi contati bene", "f10" in rag and not ("f21" in rag))
	controlla("manovra: pesca una carta", fai(s, {"t": "manovra"}) and s["giocatori"][0]["mano"].size() == 6)
	controlla("slancio: si può scartare", str(s["attesa"]["tipo"]) == "potenzia")
	var prima = s["giocatori"][0]["mano"].size()
	m.applica(s, 1)
	controlla("la carta dello slancio va negli scarti", s["giocatori"][0]["mano"].size() == prima - 1 and s["giocatori"][0]["scarti"].size() == 1)
	controlla("dopo lo slancio si muove", str(s["attesa"]["tipo"]) == "mov")
	fai(s, {"t": "fine_mov"})
	controlla("resta un'azione", int(s["turno"]["azioni"]) == 1)

	# attacco in mischia e a distanza
	s = partita("brunilde", "vesper")
	metti(s, 0, "f00")
	metti(s, 2, "f03")
	mano(s, 0, ["maglio", "incudine"])
	controlla("in mischia non si attacca da lontano", m.trova(s, {"t": "attacco"}) < 0)
	metti(s, 2, "f01")
	controlla("in mischia si attacca l'adiacente", m.trova(s, {"t": "attacco", "def": "maglio", "b": 2}) >= 0)
	s = partita("vesper", "brunilde")
	metti(s, 0, "f00")
	metti(s, 3, "f02")
	mano(s, 0, ["freccia_precisa", "tiro_teso"])
	controlla("a distanza si attacca nella stessa zona", m.trova(s, {"t": "attacco", "def": "tiro_teso", "b": 3}) >= 0)
	metti(s, 3, "f34")
	controlla("a distanza non si attacca fuori zona", m.trova(s, {"t": "attacco", "b": 3}) < 0)

	# conti del combattimento
	s = partita("brunilde", "corvo")
	metti(s, 0, "f12")
	metti(s, 2, "f13")
	mano(s, 0, ["maglio", "incudine", "finta"])
	mano(s, 1, ["schivata", "risposta", "stoccata"])
	var pv0 = int(eroe(s, 1)["pv"])
	fai(s, {"t": "attacco", "def": "maglio", "b": 2})
	controlla("tocca al difensore", str(s["attesa"]["tipo"]) == "difesa" and int(s["attesa"]["g"]) == 1)
	controlla("la carta d'attacco è coperta per chi difende", str(m.vista(s, 1)["comb"]["ca"]) == "?")
	fai(s, {"t": "nessuna"})
	controlla("senza difesa passa tutto l'attacco", int(eroe(s, 1)["pv"]) == pv0 - 5)
	controlla("chi vince con Brunilde va in guardia", m._stato(eroe(s, 0), "guardia") == 1)
	controlla("le carte giocate vanno negli scarti", s["giocatori"][0]["scarti"].size() == 1 and s["comb"].is_empty())
	pv0 = int(eroe(s, 1)["pv"])
	fai(s, {"t": "attacco", "def": "incudine", "b": 2})
	fai(s, {"t": "difendi", "def": "schivata"})
	controlla("con la difesa passa la differenza", int(eroe(s, 1)["pv"]) == pv0 - 2)
	controlla("precedenza al difensore: prima la schivata chiede dove muoversi", str(s["attesa"]["tipo"]) == "sposta_fx" and int(s["attesa"]["g"]) == 1 and not eroe(s, 1)["stati"].has("immobile"))
	fai(s, {"t": "resta"})
	controlla("poi l'effetto dell'attaccante: immobile se hai vinto", eroe(s, 1)["stati"].has("immobile"))
	controlla("finite le azioni tocca all'altro", int(s["turno"]["g"]) == 1)
	fai(s, {"t": "manovra"})
	if str(s["attesa"]["tipo"]) == "potenzia":
		fai(s, {"t": "no"})
	controlla("chi è immobile non si muove in manovra", str(s["attesa"].get("tipo", "")) != "mov" or m.trova(s, {"t": "sposta", "p": 2}) < 0)

	# annullare gli effetti
	s = partita("corvo", "brunilde")
	metti(s, 0, "f12")
	metti(s, 1, "f13")
	mano(s, 0, ["colpo_doppio"])
	mano(s, 1, ["finta"])
	fai(s, {"t": "attacco", "def": "colpo_doppio", "b": 1})
	fai(s, {"t": "difendi", "def": "finta"})
	controlla("la finta annulla l'azione in più", int(s["turno"]["azioni"]) == 1 and int(s["turno"]["g"]) == 0)

	# condizioni
	s = partita("vesper", "brunilde", "ponte")
	metti(s, 0, "o6")
	metti(s, 3, "e6")
	mano(s, 0, ["sguardo", "tiro_teso"])
	mano(s, 1, ["scudo_rovente"])
	fai(s, {"t": "strat", "def": "sguardo"})
	if str(s["attesa"]["tipo"]) == "bersaglio":
		fai(s, {"t": "bersaglio", "b": 3})
	controlla("lo stratagemma mette la condizione", m._stato(eroe(s, 1), "vulnerabile") == 2)
	pv0 = int(eroe(s, 1)["pv"])
	fai(s, {"t": "attacco", "def": "tiro_teso", "b": 3})
	fai(s, {"t": "difendi", "def": "scudo_rovente"})
	controlla("valore durante + abilità + vulnerabile", int(eroe(s, 1)["pv"]) == pv0 - 4)
	controlla("la condizione scade al turno del padrone", int(s["turno"]["g"]) == 1 and not eroe(s, 1)["stati"].has("vulnerabile"))

	# fatica e limite di mano
	s = partita("monaco", "corvo")
	s["giocatori"][0]["scarti"].append_array(s["giocatori"][0]["mazzo"])
	s["giocatori"][0]["mazzo"] = []
	pv0 = int(eroe(s, 0)["pv"])
	fai(s, {"t": "manovra"})
	controlla("mazzo finito: 2 danni di fatica", int(eroe(s, 0)["pv"]) == pv0 - 2)
	s = partita("corvo", "monaco")
	mano(s, 0, ["fiato", "fiato", "stoccata", "stoccata", "stoccata", "schivata", "schivata"])
	fai(s, {"t": "strat", "def": "fiato"})
	fai(s, {"t": "strat", "def": "fiato"})
	controlla("oltre 7 carte si scarta a fine turno", str(s["attesa"]["tipo"]) == "scarta" and s["giocatori"][0]["mano"].size() == 11)
	var guardia = 0
	while str(s["attesa"]["tipo"]) == "scarta" and guardia < 10:
		m.applica(s, 0)
		guardia += 1
	controlla("restano 7 carte", s["giocatori"][0]["mano"].size() == 7 and int(s["turno"]["g"]) == 1)

	# abilità a comando
	s = partita("malachia", "brunilde", "giardino")
	metti(s, 0, "b0")
	metti(s, 2, "a1")
	pv0 = int(eroe(s, 1)["pv"])
	controlla("abilità a comando disponibile", m.trova(s, {"t": "abilita"}) >= 0)
	fai(s, {"t": "abilita"})
	m.applica(s, 0)
	if str(s["attesa"]["tipo"]) == "bersaglio":
		fai(s, {"t": "bersaglio", "b": 2})
	controlla("l'esperimento fa 1 danno e non costa azioni", int(eroe(s, 1)["pv"]) == pv0 - 1 and int(s["turno"]["azioni"]) == 2)
	controlla("una sola volta per turno", m.trova(s, {"t": "abilita"}) < 0)

	# vittoria
	s = partita("brunilde", "corvo")
	metti(s, 0, "f12")
	metti(s, 2, "f13")
	mano(s, 0, ["maglio"])
	eroe(s, 1)["pv"] = 3
	fai(s, {"t": "attacco", "def": "maglio", "b": 2})
	fai(s, {"t": "nessuna"})
	controlla("eroe a zero: partita finita", m.finita(s) and int(s["vincitore"]) == 0 and m.opzioni(s).is_empty())
	controlla("a partita finita non si muove più nulla", not m.applica(s, 0))

	# informazioni nascoste
	s = partita("riva", "vesper")
	var v = m.vista(s, 0)
	controlla("la vista nasconde la mano altrui", v["giocatori"][1]["mano"].is_empty() and int(v["giocatori"][1]["mano_n"]) == 5)
	controlla("la vista nasconde i mazzi", v["giocatori"][0]["mazzo"].is_empty() and not v.has("pila") and not v.has("rng"))
	controlla("la vista non svela le carte nascoste", v["carte"].size() == 5)
	controlla("lo spettatore non vede nessuna mano", m.vista(s, -1)["carte"].is_empty())
	var d = m.determinizza(s, 0, 77)
	controlla("la copia per l'IA conserva la propria mano", d["giocatori"][0]["mano"] == s["giocatori"][0]["mano"])
	var uguali = 0
	for k in 20:
		if m.determinizza(s, 0, k)["giocatori"][1]["mano"] == s["giocatori"][1]["mano"]:
			uguali += 1
	controlla("la copia per l'IA rimescola la mano avversaria", uguali <= 1)
	var tutte_a = s["giocatori"][1]["mano"] + s["giocatori"][1]["mazzo"]
	var tutte_b = d["giocatori"][1]["mano"] + d["giocatori"][1]["mazzo"]
	tutte_a.sort()
	tutte_b.sort()
	controlla("senza creare o perdere carte", tutte_a == tutte_b)

	# squadre
	s = m.nuova_partita({"mappa": "giardino", "seme": 9, "giocatori": [{"combattente": "brunilde", "squadra": 0}, {"combattente": "corvo", "squadra": 1},
		{"combattente": "riva", "squadra": 0}, {"combattente": "monaco", "squadra": 1}]})
	while str(s["attesa"]["tipo"]) == "schiera":
		m.applica(s, 0)
	controlla("i compagni non sono nemici", not m.nemici(s, 0, 2) and m.nemici(s, 0, 1))
	var ia = IA.new(m)
	guardia = 0
	while not m.finita(s) and guardia < 5000:
		m.applica(s, ia.scegli(s, 1))
		guardia += 1
	controlla("la partita a squadre arriva in fondo", m.finita(s) and s["fine"] != "errore")

	# salvataggio: andata e ritorno in JSON
	s = partita("monaco", "riva", "ponte", 21)
	for k in 30:
		m.applica(s, ia.scegli(s, 1))
	var testo = JSON.stringify(s)
	var s2 = Motore.normalizza(JSON.parse_string(testo))
	controlla("lo stato salvato è identico", JSON.stringify(s2) == testo)
	guardia = 0
	while not m.finita(s2) and guardia < 5000:
		m.applica(s2, ia.scegli(s2, 0))
		guardia += 1
	controlla("la partita ripresa arriva in fondo", m.finita(s2) and s2["fine"] != "errore")

	# i quattro livelli dell'IA scelgono sempre una mossa valida
	s = partita("vesper", "malachia", "ponte", 5)
	var valide = true
	for k in 40:
		if m.finita(s):
			break
		var i = ia.scegli(s, k % 4)
		if i < 0 or i >= m.opzioni(s).size():
			valide = false
		m.applica(s, i)
	controlla("ogni livello dell'IA sceglie mosse permesse", valide)
	controlla("il consiglio è una frase", ia.consiglio(partita("corvo", "riva")).length() > 5)

	print("== prove del motore: %d fatte, %d fallite ==" % [fatte, fallite])
	quit(1 if fallite > 0 else 0)
