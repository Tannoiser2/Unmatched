class_name Rete
extends Node
## Stanze online su Firebase Realtime Database, via REST (funziona uguale su computer e nel browser).
## Chi apre la stanza (TV, computer o tablet) fa da arbitro: tiene lo stato vero e applica le mosse
## solo passando dal motore. I telefoni ricevono soltanto ciò che possono vedere:
##   game/c            catalogo pubblico della partita (carte, combattenti, arena)
##   game/s            stato pubblico (quello della TV e degli spettatori)
##   labels/<uid>      stato privato del giocatore <uid>: la sua mano e le sue scelte
##   seats/<n>         chi occupa il posto n (uid, nome, combattente scelto, ultimo segnale)
##   acts/<chiave>     le mosse inviate dai telefoni: {s: posto, k: "m", v: "sequenza:indice"}
## Le chiavi qui sotto identificano il progetto: sono pubbliche per natura (stanno in ogni pagina web
## che usa Firebase). La protezione dei dati sta nelle regole del database, non in queste chiavi.

signal posti_cambiati(posti)
signal mossa(posto, seq, indice)
signal errore(testo)

var DB := "https://flammerouge-f8669-default-rtdb.europe-west1.firebasedatabase.app"
var AUT := "https://identitytoolkit.googleapis.com/v1"
var RIN := "https://securetoken.googleapis.com/v1"
const CHIAVE := "AIzaSyCf1NQodB-J3OrdU_gHYQ1I6VJtXBk1ciU"
const RADICE := "arena"
const ASSENZA_MS := 30000

var uid := ""
var gettone := ""
var _rinnovo := ""
var _scadenza := 0
var codice := ""
var posti := {}             # "n" -> {uid, name, comb, t}
var _fatte := {}            # chiavi delle mosse già applicate
var _ascolto := false
var _tempo := 0.0
var _in_corso := false
var ora_server_scarto := 0


func _ready() -> void:
	# per le prove: `-- firebase=http://127.0.0.1:9123` usa il Firebase finto
	for a in OS.get_cmdline_user_args():
		if a.begins_with("firebase="):
			DB = a.substr(9)
			AUT = DB + "/aut"
			RIN = DB + "/rin"


func _richiesta(url: String, metodo: int = HTTPClient.METHOD_GET, corpo: String = "") -> Dictionary:
	var h = HTTPRequest.new()
	h.timeout = 12.0
	add_child(h)
	var err = h.request(url, ["Content-Type: application/json"], metodo, corpo)
	if err != OK:
		h.queue_free()
		return {"ok": false, "codice": 0, "dati": null}
	var r = await h.request_completed
	h.queue_free()
	var testo = r[3].get_string_from_utf8()
	var dati = JSON.parse_string(testo) if testo != "" else null
	return {"ok": r[0] == HTTPRequest.RESULT_SUCCESS and r[1] >= 200 and r[1] < 300, "codice": r[1], "dati": dati}


## Accesso anonimo: ogni dispositivo ottiene un'identità, che conserva per riprendere le partite.
func accedi() -> bool:
	var salvato = Contenuti.leggi_json("user://accesso.json")
	if str(salvato.get("rinnovo", "")) != "":
		_rinnovo = str(salvato["rinnovo"])
		if await _rinnova():
			return true
	var r = await _richiesta(AUT + "/accounts:signUp?key=" + CHIAVE, HTTPClient.METHOD_POST, '{"returnSecureToken":true}')
	if not r["ok"] or not (r["dati"] is Dictionary):
		errore.emit("Non riesco a collegarmi a Firebase. Controlla la connessione.")
		return false
	uid = str(r["dati"]["localId"])
	gettone = str(r["dati"]["idToken"])
	_rinnovo = str(r["dati"]["refreshToken"])
	_scadenza = Time.get_ticks_msec() + 50 * 60 * 1000
	Contenuti.scrivi_json("user://accesso.json", {"rinnovo": _rinnovo})
	return true


func _rinnova() -> bool:
	var r = await _richiesta(RIN + "/token?key=" + CHIAVE, HTTPClient.METHOD_POST,
		JSON.stringify({"grant_type": "refresh_token", "refresh_token": _rinnovo}))
	if not r["ok"] or not (r["dati"] is Dictionary):
		return false
	uid = str(r["dati"]["user_id"])
	gettone = str(r["dati"]["id_token"])
	_rinnovo = str(r["dati"]["refresh_token"])
	_scadenza = Time.get_ticks_msec() + 50 * 60 * 1000
	Contenuti.scrivi_json("user://accesso.json", {"rinnovo": _rinnovo})
	return true


func _url(percorso: String) -> String:
	return "%s/%s/rooms/%s%s.json?auth=%s" % [DB, RADICE, codice, ("/" + percorso) if percorso != "" else "", gettone]


func scrivi(percorso: String, valore) -> bool:
	var r = await _richiesta(_url(percorso), HTTPClient.METHOD_PUT, JSON.stringify(valore))
	return r["ok"]


func aggiorna(valori: Dictionary) -> bool:
	var r = await _richiesta(_url(""), HTTPClient.METHOD_PATCH, JSON.stringify(valori))
	return r["ok"]


func leggi(percorso: String):
	var r = await _richiesta(_url(percorso))
	return r["dati"] if r["ok"] else null


## Crea la stanza con un codice di quattro lettere (o riapre quello dato, per riprendere una partita).
func crea_stanza(riprendi: String = "") -> bool:
	const LETTERE := "ABCDEFGHJKLMNPQRSTUVWXYZ"
	for _tentativo in 6:
		codice = riprendi
		if codice == "":
			for _i in 4:
				codice += LETTERE[randi() % LETTERE.length()]
		var esiste = await leggi("host")
		if esiste != null and str(esiste) != uid:
			if riprendi != "":
				errore.emit("La stanza %s appartiene a un altro dispositivo." % riprendi)
				return false
			continue
		if esiste != null:
			await _richiesta(_url(""), HTTPClient.METHOD_DELETE)
		if not await scrivi("host", uid):
			continue
		await aggiorna({"created": {".sv": "timestamp"}, "status": "lobby"})
		var creata = await leggi("created")
		if creata != null:
			ora_server_scarto = int(creata) - int(Time.get_unix_time_from_system() * 1000.0)
		_fatte = {}
		posti = {}
		_ascolto = true
		return true
	errore.emit("Non riesco ad aprire la stanza. Le regole di Firebase permettono la radice «%s»?" % RADICE)
	return false


func chiudi_stanza() -> void:
	_ascolto = false
	if codice != "" and gettone != "":
		_richiesta(_url(""), HTTPClient.METHOD_DELETE)
	codice = ""


func _process(dt: float) -> void:
	if not _ascolto or codice == "":
		return
	_tempo += dt
	if _tempo < 1.0 or _in_corso:
		return
	_tempo = 0.0
	_sonda()


func _sonda() -> void:
	_in_corso = true
	if Time.get_ticks_msec() > _scadenza:
		await _rinnova()
	var p = await leggi("seats")
	var nuovi = {}
	if p is Dictionary:
		nuovi = p
	elif p is Array:
		for i in p.size():
			if p[i] != null:
				nuovi[str(i)] = p[i]
	if JSON.stringify(nuovi) != JSON.stringify(posti):
		posti = nuovi
		posti_cambiati.emit(posti)
	var a = await leggi("acts")
	if a is Dictionary:
		var chiavi = a.keys()
		chiavi.sort()
		for k in chiavi:
			if _fatte.has(k):
				continue
			_fatte[k] = true
			var v = a[k]
			if v is Dictionary and str(v.get("k", "")) == "m":
				var parti = str(v.get("v", "")).split(":")
				if parti.size() == 2 and parti[0].is_valid_int() and parti[1].is_valid_int():
					mossa.emit(int(v.get("s", -1)), int(parti[0]), int(parti[1]))
	_in_corso = false


## Vero se il telefono di quel posto non dà segnali da un po': allora gioca l'IA al suo posto.
func assente(posto: int) -> bool:
	var p = posti.get(str(posto), {})
	if p.is_empty():
		return true
	var ora = int(Time.get_unix_time_from_system() * 1000.0) + ora_server_scarto
	return ora - int(p.get("t", 0)) > ASSENZA_MS


func uid_posto(posto: int) -> String:
	return str(posti.get(str(posto), {}).get("uid", ""))


## Catalogo pubblico: solo ciò che serve a disegnare questa partita su telefoni e TV.
func pubblica_catalogo(m: Motore, s: Dictionary) -> void:
	var cat = {"carte": {}, "combattenti": {}, "mappa": {}}
	var mp = m.mappa(s).duplicate(true)
	mp.erase("_cartella")
	cat["mappa"] = mp
	for g in s["giocatori"]:
		var d = Contenuti.comb(m.cat, str(g["comb"])).duplicate(true)
		d.erase("_cartella")
		d.erase("ia")
		cat["combattenti"][g["comb"]] = d
		for voce in d["mazzo"]:
			var c = m.cat["carte"][voce["c"]]
			cat["carte"][voce["c"]] = {"nome": c["nome"], "tipo": c["tipo"], "val": c.get("val", 0), "slancio": c.get("slancio", 0), "chi": c.get("chi", "tutti"), "testo": c.get("testo", "")}
	await aggiorna({"game/c": JSON.stringify(cat), "status": "gioco"})


## Pubblica lo stato: a tutti la parte pubblica, a ciascun telefono la propria.
func pubblica(m: Motore, s: Dictionary) -> void:
	var pacco = {}
	var pub = m.vista(s, -1)
	pub["diario"] = pub["diario"].slice(-8)
	pub.erase("stat")
	pacco["game/s"] = JSON.stringify(pub)
	for g in s["giocatori"].size():
		var u = uid_posto(g)
		if u == "":
			continue
		var v = m.vista(s, g)
		v["diario"] = v["diario"].slice(-8)
		v.erase("stat")
		v["io"] = g
		pacco["labels/" + u] = JSON.stringify(v)
	if m.finita(s):
		pacco["status"] = "fine"
	await aggiorna(pacco)
