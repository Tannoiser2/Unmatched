extends SceneTree
## Prove delle regole ufficiali e degli effetti dei combattenti originali completi.
##   godot --headless --path . -s strumenti/prova_originali.gd

var m: Motore
var fatte := 0
var fallite := 0

const GB := "unmatchedt_golden_bat"
const SM := "unmatchedt_spider_man"
const BL := "unmatchedt_bruce_lee"
const BE := "unmatchedt_bullseye"


func controlla(nome: String, vero: bool) -> void:
	fatte += 1
	if not vero:
		fallite += 1
		print("  NO  ", nome)


func c(n: int) -> String:
	return "unmatchedt_%d_00" % n


func partita(a: String, b: String, mappa: String = "sarpedon", seme: int = 3) -> Dictionary:
	var s = m.nuova_partita({"mappa": mappa, "seme": seme, "giocatori": [{"combattente": a, "nome": "A"}, {"combattente": b, "nome": "B"}]})
	while str(s["attesa"].get("tipo", "")) == "schiera":
		m.applica(s, 0)
	return s


func mano(s: Dictionary, g: int, carte: Array) -> void:
	var gg = s["giocatori"][g]
	gg["mazzo"].append_array(gg["mano"])
	gg["mano"] = []
	for d in carte:
		for k in gg["mazzo"]:
			if s["carte"][k] == d:
				gg["mazzo"].erase(k)
				gg["mano"].append(k)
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
		s["attesa"]["opz"] = m._opz_azione(s, int(s["attesa"].get("g", -1)))


func fai(s: Dictionary, filtro: Dictionary) -> bool:
	var i = m.trova(s, filtro)
	if i < 0:
		return false
	return m.applica(s, i)


func eroe(s: Dictionary, g: int) -> Dictionary:
	return m._eroe(s, g)


## Fa ripartire la memoria del turno dalle posizioni attuali (come se il turno cominciasse ora).
func fermo_qui(s: Dictionary) -> void:
	var partenze = {}
	for q in s["pedine"]:
		partenze[str(q["id"])] = str(q["nodo"])
	s["turno"]["partenze"] = partenze


func _init() -> void:
	m = Motore.new(Contenuti.carica())

	# ── regole ufficiali ──
	var s = m.nuova_partita({"mappa": "fucina", "seme": 3, "giocatori": [{"combattente": "brunilde", "nome": "A"}, {"combattente": "corvo", "nome": "B"}]})
	while str(s["attesa"].get("tipo", "")) == "schiera":
		m.applica(s, 0)
	var gol = -1
	for q in s["pedine"]:
		if int(q["g"]) == 0 and q["tipo"] == "gregario":
			gol = int(q["id"])
	s["giocatori"][0]["scarti"].append_array(s["giocatori"][0]["mazzo"])
	s["giocatori"][0]["mazzo"] = []
	var pe = int(eroe(s, 0)["pv"])
	var pg = int(s["pedine"][gol]["pv"])
	fai(s, {"t": "manovra"})
	controlla("fatica: 2 danni all'eroe", int(eroe(s, 0)["pv"]) == pe - 2)
	controlla("fatica: 2 danni anche al gregario", int(s["pedine"][gol]["pv"]) == max(0, pg - 2))
	controlla("nessun limite di giri nelle partite normali", int(s["regole"]["turni_max"]) == 0)

	s = partita(GB, SM)
	metti(s, 0, "n3")
	metti(s, 1, "n4")
	fermo_qui(s)
	mano(s, 0, [c(717), c(712)])
	mano(s, 1, [c(310), c(300)])
	eroe(s, 1)["stati"]["guardia"] = {"n": 9, "scade": "inizio"}
	fai(s, {"t": "attacco", "def": c(712), "b": 1})
	controlla("Senso di ragno: il valore dell'attacco viene dichiarato", int(s["comb"].get("rivelato", -1)) == 1 and "valore 1" in str(s["attesa"].get("msg", "")))
	fai(s, {"t": "nessuna"})
	while str(s["attesa"].get("tipo", "")) == "bersaglio":
		m.applica(s, 0)
	controlla("senza danni vince il difensore anche senza carta", int(s["turno"]["vinti"].get("1", 0)) == 1)
	eroe(s, 1)["stati"].erase("guardia")

	# ── Golden Bat e Spider-Man ──
	s = partita(GB, SM)
	metti(s, 0, "n3")
	metti(s, 1, "n4")
	fermo_qui(s)
	mano(s, 0, [c(717)])
	mano(s, 1, [c(310)])
	pe = int(eroe(s, 1)["pv"])
	fai(s, {"t": "attacco", "def": c(717), "b": 1})
	fai(s, {"t": "difendi", "def": c(310)})
	controlla("Il primo supereroe +2 e Web Shooters: al massimo 2 danni", int(eroe(s, 1)["pv"]) == pe - 2)

	s = partita(GB, SM)
	metti(s, 0, "n3")
	metti(s, 1, "n4")
	fermo_qui(s)
	s["turno"]["manovre"] = 1
	mano(s, 0, [c(717)])
	mano(s, 1, [c(300)])
	pe = int(eroe(s, 1)["pv"])
	var pa = int(eroe(s, 0)["pv"])
	fai(s, {"t": "attacco", "def": c(717), "b": 1})
	fai(s, {"t": "difendi", "def": c(300)})
	controlla("dopo una manovra niente +2 (5 contro 3)", int(eroe(s, 1)["pv"]) == pe - 2)
	controlla("Counter-Attack: 2 danni se l'attacco vale 4 o più", int(eroe(s, 0)["pv"]) == pa - 2)

	s = partita(SM, GB)
	metti(s, 0, "n3")
	metti(s, 1, "n4")
	fermo_qui(s)
	mano(s, 0, [c(311), c(308)])
	mano(s, 1, [])
	pe = int(eroe(s, 1)["pv"])
	fai(s, {"t": "strat", "def": c(311)})
	controlla("With Great Power: un'azione in più", int(s["turno"]["azioni"]) == 2)
	fai(s, {"t": "attacco", "def": c(308), "b": 1})
	fai(s, {"t": "nessuna"})
	controlla("With Great Power: +1 agli attacchi del turno", int(eroe(s, 1)["pv"]) == pe - 5)
	controlla("Thwip!: se vinci ti piazzi nella tua zona", str(s["attesa"].get("tipo", "")) == "schiera" and int(s["attesa"].get("g", -1)) == 0)

	s = partita(SM, GB)
	metti(s, 0, "n3")
	metti(s, 1, "n4")
	fermo_qui(s)
	metti(s, 0, "n2")
	metti(s, 0, "n3")
	s["turno"]["partenze"]["0"] = "n1"
	mano(s, 0, [c(303)])
	mano(s, 1, [])
	pe = int(eroe(s, 1)["pv"])
	fai(s, {"t": "attacco", "def": c(303), "b": 1})
	fai(s, {"t": "nessuna"})
	controlla("Momentous Shift: vale 5 se ti sei mosso", int(eroe(s, 1)["pv"]) == pe - 5)

	s = partita(SM, GB)
	metti(s, 0, "n3")
	metti(s, 1, "n4")
	fermo_qui(s)
	mano(s, 0, [c(304)])
	mano(s, 1, [])
	fai(s, {"t": "attacco", "def": c(304), "b": 1})
	fai(s, {"t": "nessuna"})
	var n1 = s["giocatori"][1]["mano"].size()
	m._pesca(s, 1, 2, true)
	controlla("Right in the Face!: l'avversario non pesca per il turno", s["giocatori"][1]["mano"].size() == n1)

	s = partita(GB, SM)
	metti(s, 0, "n3")
	metti(s, 1, "n4")
	fermo_qui(s)
	mano(s, 0, [c(709)])
	mano(s, 1, [])
	fai(s, {"t": "attacco", "def": c(709), "b": 1})
	fai(s, {"t": "nessuna"})
	fai(s, {"t": "manovra"})
	if str(s["attesa"].get("tipo", "")) == "potenzia":
		fai(s, {"t": "no"})
	controlla("Terrifying Roar: nessuno lascia il suo spazio", str(s["attesa"].get("tipo", "")) != "mov" or m.trova(s, {"t": "sposta"}) < 0)

	# ── Bruce Lee ──
	s = partita(BL, SM)
	metti(s, 0, "n3")
	metti(s, 1, "n4")
	fermo_qui(s)
	mano(s, 0, [c(912), c(911)])
	eroe(s, 1)["pv"] = 2
	fai(s, {"t": "strat", "def": c(912)})
	controlla("Nunchaku: un'azione in più", int(s["turno"]["azioni"]) == 2)
	fai(s, {"t": "strat", "def": c(911)})
	if str(s["attesa"].get("tipo", "")) == "bersaglio":
		fai(s, {"t": "bersaglio", "b": 1})
	controlla("One-Inch Punch che sconfigge torna in mano (e la partita finisce)", m.finita(s))

	s = partita(BL, SM)
	metti(s, 0, "n3")
	metti(s, 1, "n4")
	fermo_qui(s)
	mano(s, 0, [c(921)])
	for k in s["giocatori"][0]["mazzo"]:
		if s["carte"][k] == c(915):
			s["giocatori"][0]["mazzo"].erase(k)
			s["giocatori"][0]["scarti"].append(k)
			break
	fai(s, {"t": "strat", "def": c(921)})
	controlla("HOO! WHAAAAAA!: si sceglie una carta Jeet Kune Do dagli scarti", str(s["attesa"].get("tipo", "")) == "scegli_scarto")
	fai(s, {"t": "scarto"})
	controlla("la carta scelta torna in mano e si guadagna un'azione", s["giocatori"][0]["mano"].size() == 1 and int(s["turno"]["azioni"]) == 2)

	# ── Bullseye ──
	s = partita(BE, GB)
	metti(s, 0, "n3")
	metti(s, 1, "n4")
	fermo_qui(s)
	mano(s, 0, [c(514), c(519)])
	mano(s, 1, [])
	pe = int(eroe(s, 1)["pv"])
	fai(s, {"t": "attacco", "def": c(514), "b": 1})
	fai(s, {"t": "nessuna"})
	controlla("I Planned To Be Here: vale 5 se non ti sei mosso", int(eroe(s, 1)["pv"]) == pe - 5)
	var nm = s["giocatori"][0]["mano"].size()
	fai(s, {"t": "strat", "def": c(519)})
	controlla("Study The Target dopo un combattimento vinto: 3 carte e un'azione", s["giocatori"][0]["mano"].size() == nm - 1 + 3 and int(s["turno"]["azioni"]) == 1)

	s = partita(BE, GB)
	metti(s, 0, "n3")
	metti(s, 1, "n4")
	fermo_qui(s)
	mano(s, 0, [c(513), c(512)])
	mano(s, 1, [])
	fai(s, {"t": "attacco", "def": c(513), "b": 1})
	fai(s, {"t": "nessuna"})
	controlla("I Never Miss: si può potenziare l'attacco", str(s["attesa"].get("tipo", "")) == "potenzia_att")
	pe = int(eroe(s, 1)["pv"])
	fai(s, {"t": "potenzia_att", "def": c(512)})
	controlla("il potenziamento aggiunge lo slancio della carta scartata", int(eroe(s, 1)["pv"]) == pe - 5)

	print("== prove dei combattenti originali: %d fatte, %d fallite ==" % [fatte, fallite])
	quit(1 if fallite > 0 else 0)
