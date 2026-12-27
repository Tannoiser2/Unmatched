class_name Tutorial
extends Control
## Nove lezioni con vere situazioni di gioco e turni guidati.
## Ogni lezione prepara una partita vera (stesso motore) e una lista di passi:
##   leggi   testo da leggere, si prosegue con «Avanti»
##   fai     l'unica scelta permessa in quel momento (le altre sono spente)
## Le mosse dell'avversario sono previste dalla lezione, così la situazione è sempre quella spiegata.

signal vai(nome, dati)

const LEZIONI := [
	{"titolo": "1. Interfaccia e preparazione", "io": "brunilde", "avv": "corvo", "mappa": "fucina", "seme": 11,
		"passi": [
			{"leggi": "Benvenuto nell'arena. Ai lati ci sono le plance: a sinistra la tua, a destra quella dell'avversario, con punti vita, carte in mano e carte nel mazzo.", "luce": "plance"},
			{"leggi": "Al centro c'è l'arena. I cerchi sono i nodi, le linee tratteggiate i collegamenti. L'anello colorato di ogni nodo indica la sua zona. Puoi trascinare l'arena e ingrandirla con la rotella o con due dita.", "luce": "mappa"},
			{"leggi": "La pedina grande è il tuo eroe, Brunilde. Ha anche un gregario, il Golem d'ottone, che va schierato prima di cominciare: tocca uno dei nodi illuminati, nella zona della tua eroina.", "luce": "mappa"},
			{"fai": {"t": "schiera"}, "testo": "Tocca un nodo illuminato per schierare il Golem."},
			{"leggi": "In basso c'è la tua mano: cinque carte. Le carte sono i comandi del gioco: quando una carta si può usare ha il bordo dorato, e basta toccarla. Passaci sopra col mouse per vederla ingrandita.", "luce": "mano"},
			{"leggi": "In alto leggi di chi è il turno e quante azioni restano. «Consiglio» ti suggerisce una mossa, «Regole» apre il regolamento alla pagina giusta. Lezione finita: nella prossima ci si muove.", "luce": "fascia"}]},
	{"titolo": "2. Movimento", "io": "brunilde", "avv": "corvo", "mappa": "fucina", "seme": 12, "schiera": true,
		"passi": [
			{"leggi": "Ogni turno hai due azioni. La più comune è la Manovra: peschi una carta e poi puoi muovere le tue pedine. Premi «Manovra», a destra sopra la mano.", "luce": "pulsanti"},
			{"fai": {"t": "manovra"}, "testo": "Premi «Manovra»."},
			{"leggi": "Hai pescato una carta. Ora il gioco ti chiede se vuoi scartarne una per fare più strada: per adesso no. Premi «Non scarto».", "luce": "pulsanti"},
			{"fai": {"t": "no"}, "testo": "Premi «Non scarto»."},
			{"leggi": "Brunilde ha movimento 2: può fare fino a due passi lungo i collegamenti. Tocca Brunilde: si illuminano i nodi che può raggiungere. Poi tocca il nodo dove vuoi andare.", "luce": "mappa"},
			{"fai": {"t": "sposta"}, "testo": "Tocca Brunilde, poi un nodo illuminato."},
			{"leggi": "Puoi muovere anche il Golem, oppure fermarti qui. Le tue pedine possono attraversarsi fra loro, ma non attraversano i nemici. Premi «Fine movimento».", "luce": "pulsanti"},
			{"fai": {"t": "fine_mov"}, "testo": "Premi «Fine movimento»."},
			{"leggi": "Hai speso la prima azione. Avvicinarsi è indispensabile per chi combatte in mischia, come Brunilde: può attaccare solo nemici su nodi adiacenti."}]},
	{"titolo": "3. Gestione delle carte", "io": "brunilde", "avv": "corvo", "mappa": "fucina", "seme": 13, "schiera": true,
		"mano": ["maglio", "scudo_rovente", "passo_laterale", "tempra", "finta"],
		"passi": [
			{"leggi": "Guarda la tua mano. Il colore dice il tipo: rosso Attacco, azzurro Difesa, viola Versatile (attacco o difesa), oro Stratagemma. Il numero in alto è il valore.", "luce": "mano"},
			{"leggi": "Il numero in basso a destra è lo Slancio. Durante una manovra puoi scartare una carta per aggiungere il suo slancio al movimento di tutte le tue pedine. Proviamo: premi «Manovra».", "luce": "mano"},
			{"fai": {"t": "manovra"}, "testo": "Premi «Manovra»."},
			{"leggi": "Ora tocca «Passo laterale»: ha slancio 3. Scartandola, Brunilde potrà fare 2 + 3 = 5 passi.", "luce": "mano"},
			{"fai": {"t": "potenzia", "def": "passo_laterale"}, "testo": "Tocca la carta «Passo laterale»."},
			{"leggi": "Guarda quanti nodi si illuminano adesso. Muovi Brunilde verso Corvo, poi premi «Fine movimento».", "luce": "mappa"},
			{"fai": {"t": "sposta"}, "testo": "Tocca Brunilde, poi un nodo lontano."},
			{"fai": {"t": "fine_mov"}, "testo": "Premi «Fine movimento»."},
			{"leggi": "Attenzione: le carte non tornano. Il mazzo ha 30 carte e non si rimescola. Ogni carta scartata per correre è una carta in meno per colpire o difendersi. A fine turno puoi tenerne al massimo 7."}]},
	{"titolo": "4. Attacco", "io": "brunilde", "avv": "corvo", "mappa": "fucina", "seme": 14, "schiera": true,
		"mano": ["maglio", "incudine", "scudo_rovente", "finta", "sangue_freddo"], "mano_avv": ["fiato", "provocazione", "fiato"],
		"posizioni": {"io": "f12", "avv": "f13"}, "risposte": [{"t": "nessuna"}, {"t": "nessuna"}],
		"passi": [
			{"leggi": "Brunilde è adiacente a Corvo: può attaccarlo. Per attaccare si gioca una carta Attacco o Versatile. Tocca «Colpo di maglio», valore 5.", "luce": "mano"},
			{"fai": {"t": "attacco", "def": "maglio"}, "testo": "Tocca «Colpo di maglio». Se serve, tocca poi Corvo."},
			{"leggi": "La tua carta è stata giocata coperta; Corvo non aveva difese utili e non ne ha giocate. Senza difesa passa tutto: 5 danni. Con una difesa avresti inflitto solo la differenza."},
			{"leggi": "Hai ancora un'azione. Attacca di nuovo con «Tra martello e incudine»: se vinci il combattimento, il suo effetto lascia Corvo immobile nel suo prossimo turno.", "luce": "mano"},
			{"fai": {"t": "attacco", "def": "incudine"}, "testo": "Tocca «Tra martello e incudine»."},
			{"leggi": "Altri 4 danni, e Corvo è immobile: vedi il dischetto grigio sopra la sua pedina. Hai vinto il combattimento, quindi l'abilità di Brunilde l'ha anche messa in guardia (dischetto azzurro): +1 alla difesa fino al suo prossimo turno."}]},
	{"titolo": "5. Difesa", "io": "brunilde", "avv": "corvo", "mappa": "fucina", "seme": 15, "schiera": true,
		"mano": ["scudo_rovente", "corazza", "finta", "maglio", "tempra"], "mano_avv": ["stoccata", "affondo_finale", "lama_danzante", "stoccata"],
		"posizioni": {"io": "f12", "avv": "f13"}, "primo": "avv", "mosse_avv": [{"t": "attacco", "def": "stoccata"}, {"t": "resta"}, {"t": "attacco", "def": "affondo_finale"}],
		"passi": [
			{"leggi": "Stavolta comincia Corvo, e ti attacca subito. Quando una tua pedina viene attaccata puoi rispondere con una carta Difesa o Versatile, oppure incassare."},
			{"fai": {"t": "difendi", "def": "scudo_rovente"}, "testo": "Corvo attacca con una carta coperta. Difenditi con «Scudo rovente»."},
			{"leggi": "La Stoccata valeva 4, il tuo scudo 4: nessun danno. Hai vinto il combattimento come difensore, quindi lo Scudo rovente ha inflitto 1 danno a Corvo. Difendere bene può fare male."},
			{"fai": {"t": "difendi", "def": "finta"}, "testo": "Corvo attacca ancora. Prova la «Finta»: vale solo 2, ma annulla gli effetti della sua carta."},
			{"leggi": "L'Affondo finale valeva 5. La Finta vale 2, più 1 perché Brunilde era in guardia dopo la parata di prima: hai subito 2 danni. La Finta cancella gli effetti avversari, ma un valore basso para poco. Scegliere la difesa giusta è metà del gioco."},
			{"leggi": "Ricorda: «Corazza a piastre» era in mano ma non potevi usarla, perché è una carta «solo gregari» e l'attaccato era l'eroe. E a volte conviene non difendersi affatto, per tenere le carte: lo vedremo nella lezione 8."}]},
	{"titolo": "6. Abilità speciali", "io": "malachia", "avv": "brunilde", "mappa": "giardino", "seme": 16, "schiera": true,
		"mano": ["fiala", "bisturi", "fumo", "elisir", "artigli"], "posizioni": {"io": "b0", "avv": "a1"},
		"passi": [
			{"leggi": "Ogni combattente ha un'abilità solo sua, scritta sulla plancia. Ora giochi il Dottor Malachia: la sua, «Esperimento», si attiva a comando, una volta per turno e senza spendere azioni.", "luce": "plance"},
			{"fai": {"t": "abilita"}, "testo": "Premi «Esperimento», accanto a «Manovra»."},
			{"leggi": "L'Esperimento chiede di scartare una carta. Scarta quella che ti serve meno: qui gli «Artigli», che può usare solo il gregario.", "luce": "mano"},
			{"fai": {"t": "scarta", "def": "artigli"}, "testo": "Tocca «Artigli» per scartarla."},
			{"fai": {"t": "bersaglio", "b": 2}, "facoltativo": true, "testo": "Scegli il bersaglio fra i nemici nella zona di Malachia: tocca Brunilde."},
			{"leggi": "Un danno sicuro, senza che l'avversario possa difendersi, e hai ancora due azioni. Altre abilità sono sempre attive: quella di Brunilde scatta quando vince un combattimento, quella dell'Arciera quando tira da lontano."},
			{"leggi": "Anche gli Stratagemmi ignorano le difese. Gioca «Fiala corrosiva»: 3 danni a un nemico nella tua zona.", "luce": "mano"},
			{"fai": {"t": "strat", "def": "fiala", "p": 0}, "testo": "Tocca «Fiala corrosiva». Se il gioco chiede chi la lancia, tocca Malachia."},
			{"fai": {"t": "bersaglio", "b": 2}, "facoltativo": true, "testo": "Scegli il bersaglio: tocca Brunilde."},
			{"leggi": "Malachia vince così: poco alla volta, con danni che non si parano. Ogni combattente chiede un modo diverso di giocare: la scheda «Combattenti» nel menu li descrive tutti."}]},
	{"titolo": "7. Strategia avanzata", "io": "vesper", "avv": "brunilde", "mappa": "ponte", "seme": 17, "schiera": true,
		"mano": ["tiro_teso", "freccia_precisa", "balzo_indietro", "velo_bruma", "sguardo"], "mano_avv": ["scudo_rovente", "maglio", "maglio"],
		"posizioni": {"io": "o6", "avv": "e6"}, "risposte": [{"t": "difendi", "def": "scudo_rovente"}, {"t": "nessuna"}],
		"passi": [
			{"leggi": "Dama Vesper combatte a distanza: colpisce chiunque sia nella sua stessa zona, anche senza essergli adiacente. Brunilde è sul ponte, due nodi più in là: tu la vedi, lei non può toccarti.", "luce": "mappa"},
			{"leggi": "Prima prepara il colpo. Lo stratagemma «Sguardo nella nebbia» rende vulnerabile un nemico nella tua zona: +2 ai danni che subirà in combattimento.", "luce": "mano"},
			{"fai": {"t": "strat", "def": "sguardo"}, "testo": "Tocca «Sguardo nella nebbia»."},
			{"fai": {"t": "bersaglio", "b": 3}, "facoltativo": true, "testo": "Nella tua zona ci sono due nemici: tocca Brunilde, l'eroina."},
			{"leggi": "Ora «Tiro teso»: vale 3, +2 perché il bersaglio non è adiacente, +1 per l'abilità di Vesper. E Brunilde è vulnerabile.", "luce": "mano"},
			{"fai": {"t": "attacco", "def": "tiro_teso", "b": 3}, "testo": "Tocca «Tiro teso», poi Brunilde."},
			{"leggi": "Brunilde ha parato con lo Scudo rovente (4): 6 contro 4 fa 2 danni, più 2 perché vulnerabile. Le combinazioni contano più delle singole carte: prima si prepara, poi si colpisce."},
			{"leggi": "Altre idee da maestro. Conta le carte: gli scarti sono pubblici, e se le difese migliori dell'avversario sono già uscite, è il momento di attaccare. Tieni i nodi a più zone se tiri da lontano. E non stare adiacente a chi picchia più forte di te."}]},
	{"titolo": "8. Gestione delle risorse", "io": "brunilde", "avv": "riva", "mappa": "fucina", "seme": 18, "schiera": true,
		"mano": ["scudo_rovente", "maglio", "mantice", "corazza"], "mano_avv": ["pistola", "pistola", "bottino"],
		"posizioni": {"io": "f11", "avv": "f23"}, "primo": "avv", "mosse_avv": [{"t": "attacco", "def": "pistola", "btipo": "gregario"}, {"t": "manovra"}, {"t": "no"}, {"t": "fine_mov"}],
		"passi": [
			{"leggi": "Le carte sono la risorsa più preziosa: 30 in tutto, e non tornano. Quando il mazzo finisce, ogni carta che dovresti pescare costa 2 danni a ognuna delle tue pedine: è la fatica."},
			{"fai": {"t": "nessuna"}, "testo": "Un marinaio spara al tuo Golem con una carta da poco. Non sprecare una difesa: premi «Nessuna difesa»."},
			{"leggi": "Il Golem ha perso 3 punti vita, ma tu hai conservato le difese per Brunilde. Difendere un gregario contro un colpo leggero è quasi sempre uno spreco; difendere l'eroe contro un colpo pesante quasi mai."},
			{"leggi": "Ora tocca a te. Lo stratagemma «Soffio del mantice» fa pescare 2 carte e prepara il prossimo attacco dell'eroina. Rifornirsi al momento giusto vale più di un attacco debole.", "luce": "mano"},
			{"fai": {"t": "strat", "def": "mantice"}, "testo": "Tocca «Soffio del mantice»."},
			{"leggi": "Regole pratiche: non scendere sotto le tre carte in mano se l'avversario può raggiungerti; non scartare per lo slancio le carte migliori; guarda sempre quante carte restano nei due mazzi. Chi arriva in fondo con più carte di solito vince."}]},
	{"titolo": "9. Partita completa assistita", "io": "brunilde", "avv": "corvo", "mappa": "fucina", "seme": 19, "libera": true,
		"passi": [
			{"leggi": "Ultima lezione: un duello vero, dall'inizio alla fine, contro un avversario alle prime armi. A ogni tua decisione trovi qui un consiglio: puoi seguirlo o fare di testa tua. Buona fortuna!"}]},
]

var tavolo: Tavolo
var lez: Dictionary
var passo := 0
var pannello: PanelContainer
var testo: Label
var avanti: Button
var luce: Control
var elenco: Control
var _t := 0.0
var _risposte := []
var _mosse_avv := []


func _ready() -> void:
	theme = Gioco.tema
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mostra_elenco()


func _mostra_elenco() -> void:
	for c in get_children():
		c.queue_free()
	tavolo = null
	elenco = Control.new()
	elenco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(elenco)
	var corpo = Schermate.cornice(elenco, "Tutorial", func(): vai.emit("menu", {}))
	corpo.add_child(Gioco.a_capo(Gioco.etichetta("Nove lezioni brevi, ciascuna con una situazione di gioco vera. Si possono fare in ordine o saltare a quella che serve.", 22, Gioco.PERGAMENA_SCURA), 600))
	var g = GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_child(g)
	for i in LEZIONI.size():
		var b = Gioco.pulsante(str(LEZIONI[i]["titolo"]), func(): _avvia(i), 23)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		g.add_child(b)


func prova(arg: Dictionary) -> void:
	if arg.has("lezione"):
		_avvia(int(arg["lezione"]))


func _avvia(i: int) -> void:
	for c in get_children():
		c.queue_free()
	lez = LEZIONI[i]
	passo = 0
	_risposte = lez.get("risposte", []).duplicate(true)
	_mosse_avv = lez.get("mosse_avv", []).duplicate(true)
	var m = Gioco.motore
	var giocatori = [{"combattente": lez["io"], "nome": "Tu", "tipo": "umano"}, {"combattente": lez["avv"], "nome": str(Contenuti.comb(Gioco.cat, lez["avv"])["eroe"]["nome"]), "tipo": "bot", "bot": 0}]
	if str(lez.get("primo", "io")) == "avv":
		giocatori.reverse()
	var io = 0 if str(lez.get("primo", "io")) == "io" else 1
	var cfg = {"mappa": lez["mappa"], "seme": int(lez["seme"]), "giocatori": giocatori}
	var s = m.nuova_partita(cfg)
	if lez.get("schiera", false):
		while not m.finita(s) and str(s["attesa"]["tipo"]) == "schiera":
			m.applica(s, 0)
	_prepara(s, io)
	tavolo = Tavolo.new()
	add_child(tavolo)
	tavolo.uscita.connect(_mostra_elenco)
	if not lez.get("libera", false):
		tavolo.filtro_tutorial = _permessa
	tavolo.dopo_mossa = _dopo_mossa
	tavolo.avvia(cfg, s, {"tutorial": true})
	tavolo.set_process(false)
	_crea_pannello()
	_mostra_passo()


func _prepara(s: Dictionary, io: int) -> void:
	var m = Gioco.motore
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
	# le scelte già calcolate vanno rifatte con la nuova situazione
	if not s["attesa"].is_empty() and str(s["attesa"]["tipo"]) == "azione":
		s["attesa"]["opz"] = m._opz_azione(s, int(s["attesa"]["g"]))


func _combacia(o: Dictionary, f: Dictionary) -> bool:
	for k in f:
		var v = o.get(k)
		if k == "def":
			v = tavolo.s["carte"].get(str(o.get("c", "")), "")
		if str(v) != str(f[k]):
			return false
	return true


func _permessa(o: Dictionary) -> bool:
	if passo >= lez["passi"].size():
		return true
	var p = lez["passi"][passo]
	if not p.has("fai"):
		return false
	if _combacia(o, p["fai"]):
		return true
	# scelte di contorno sempre permesse: chi usa la carta, il bersaglio, il nodo
	return str(o["t"]) == str(p["fai"]["t"]) and not p["fai"].has("def")


func _crea_pannello() -> void:
	luce = Control.new()
	luce.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	luce.mouse_filter = Control.MOUSE_FILTER_IGNORE
	luce.draw.connect(_disegna_luce)
	add_child(luce)
	pannello = PanelContainer.new()
	pannello.add_theme_stylebox_override("panel", Gioco.riquadro(Color(Gioco.INCHIOSTRO, 0.97), Gioco.ORO, 3, 12, 16))
	add_child(pannello)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pannello.add_child(v)
	var hb = HBoxContainer.new()
	v.add_child(hb)
	var t = Gioco.titolo(str(lez["titolo"]), 22)
	t.name = "T"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(t)
	hb.add_child(Gioco.pulsante("Lezioni", _mostra_elenco, 16))
	testo = Gioco.a_capo(Gioco.etichetta("", 22, Gioco.PERGAMENA), 520)
	v.add_child(testo)
	avanti = Gioco.pulsante("Avanti", _avanti, 22)
	v.add_child(avanti)
	resized.connect(_metti_pannello)
	_metti_pannello()


func _metti_pannello() -> void:
	if pannello == null or tavolo == null or not is_instance_valid(tavolo) or tavolo.mappa == null:
		return
	# in basso sull'arena, appena sopra la mano: non copre le pedine delle lezioni
	var larg = max(360.0, tavolo.mappa.size.x - 20.0)
	pannello.size = Vector2(larg, 0)
	pannello.reset_size()
	pannello.size.x = larg
	pannello.position = Vector2(tavolo.mappa.position.x + 10, tavolo.zona_mano.position.y - pannello.size.y - 8)


func _mostra_passo() -> void:
	var passi = lez["passi"]
	if passo >= passi.size():
		if lez.get("libera", false):
			pannello.visible = true
			avanti.visible = false
			tavolo.set_process(true)
			_dopo_mossa()
			return
		testo.text = "Lezione completata."
		avanti.text = "Torna alle lezioni"
		avanti.visible = true
		tavolo.set_process(false)
		return
	var p = passi[passo]
	avanti.text = "Avanti"
	if p.has("leggi"):
		testo.text = str(p["leggi"])
		avanti.visible = true
		tavolo.set_process(false)
		tavolo._pulisci_scelte()
		tavolo._pulsanti([])
	else:
		testo.text = str(p.get("testo", ""))
		avanti.visible = false
		tavolo.set_process(false)
		_manda_avanti_avversario()
	pannello.reset_size()
	_metti_pannello()
	luce.queue_redraw()


func _avanti() -> void:
	if passo >= lez["passi"].size():
		_mostra_elenco()
		return
	passo += 1
	if tavolo != null:
		tavolo.ultima = {}
	_mostra_passo()
	if passo < lez["passi"].size() and lez["passi"][passo].has("fai") and tavolo != null and not tavolo.occupato:
		tavolo._dopo()


## Dopo ogni mossa: se era quella richiesta si va avanti; l'avversario segue il copione.
func _dopo_mossa() -> void:
	if tavolo == null or tavolo.s.is_empty():
		return
	var m = Gioco.motore
	var s = tavolo.s
	if lez.get("libera", false):
		if passo >= lez["passi"].size() and not m.finita(s) and not s["attesa"].is_empty() and tavolo.tipo_posto(int(s["attesa"]["g"])) == "umano":
			testo.text = "Consiglio: " + Gioco.ia.consiglio(s)
		return
	var passi = lez["passi"]
	var avanzato = false
	if passo < passi.size() and passi[passo].has("fai") and not tavolo.ultima.is_empty():
		var u = tavolo.ultima
		tavolo.ultima = {}
		if tavolo.tipo_posto(int(u["_g"])) == "umano" and str(u["t"]) == str(passi[passo]["fai"]["t"]):
			passo += 1
			avanzato = true
	# i passi facoltativi (per esempio «scegli il bersaglio» quando ce n'è uno solo) si saltano da soli
	while passo < passi.size() and passi[passo].has("fai") and passi[passo].get("facoltativo", false) and not m.finita(s) \
			and not s["attesa"].is_empty() and tavolo.tipo_posto(int(s["attesa"]["g"])) == "umano":
		var serve = false
		for o in m.opzioni(s):
			if _combacia(o, passi[passo]["fai"]):
				serve = true
		if serve:
			break
		passo += 1
		avanzato = true
	if avanzato:
		_mostra_passo()
		return
	if m.finita(s) or s["attesa"].is_empty():
		return
	if passo < passi.size() and passi[passo].has("fai") and tavolo.tipo_posto(int(s["attesa"]["g"])) != "umano":
		_manda_avanti_avversario()


func _manda_avanti_avversario() -> void:
	if tavolo == null or tavolo.occupato:
		return
	var m = Gioco.motore
	var s = tavolo.s
	if m.finita(s) or s["attesa"].is_empty():
		return
	var g = int(s["attesa"]["g"])
	if tavolo.tipo_posto(g) == "umano":
		return
	var copione = _risposte if str(s["attesa"]["tipo"]) == "difesa" else _mosse_avv
	var i = -1
	if not copione.is_empty():
		i = m.trova(s, copione[0])
		if i >= 0:
			copione.pop_front()
	if i < 0:
		if copione.is_empty() and str(s["attesa"]["tipo"]) == "azione":
			return  # il copione è finito: l'avversario aspetta
		i = Gioco.ia._rapida(m.determinizza(s, g, 1))
	await get_tree().create_timer(0.6).timeout
	if tavolo != null:
		tavolo._applica(i)


func _process(dt: float) -> void:
	_t += dt
	if luce != null and is_instance_valid(luce):
		luce.queue_redraw()


func _disegna_luce() -> void:
	if tavolo == null or not is_instance_valid(tavolo) or passo >= lez["passi"].size():
		return
	var r = Rect2()
	match str(lez["passi"][passo].get("luce", "")):
		"mano":
			r = Rect2(tavolo.zona_mano.position, tavolo.zona_mano.size)
		"mappa":
			r = Rect2(tavolo.mappa.position, tavolo.mappa.size)
		"plance":
			r = Rect2(tavolo.plance[0].position, tavolo.plance[0].size)
		"pulsanti":
			r = Rect2(tavolo.zona_mano.position + tavolo.riga_pulsanti.position, tavolo.riga_pulsanti.size)
		"fascia":
			r = Rect2(0, 0, size.x, 60)
		_:
			return
	var a = 0.55 + 0.45 * sin(_t * 4.0)
	luce.draw_rect(r.grow(-3), Color(Gioco.ORO, a), false, 5)
