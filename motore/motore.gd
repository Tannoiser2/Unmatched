class_name Motore
extends RefCounted
## Motore di gioco parametrico di Unmatched.
## Non conosce nessun combattente: legge tutto dal catalogo (carte, combattenti, mappe).
## Lo stato della partita è un Dictionary fatto solo di numeri interi, stringhe, Array e
## Dictionary con chiavi stringa: si salva e si spedisce in rete così com'è.
## Ogni decisione passa da `attesa`: chi deve scegliere e l'elenco delle scelte permesse.
## `applica(stato, indice)` è l'unico modo di far avanzare la partita: così locale, rete,
## IA e simulatore usano la stessa strada e nessuno può fare un'azione non consentita.

const REGOLE_BASE := {
	"azioni_per_turno": 2, "limite_mano": 7, "mano_iniziale": 5, "pesca_manovra": 1,
	"danno_fatica": 2, "vittoria": "eroi", "turni_max": 0, "priorita": "difensore",
}
## Quando scade ogni condizione: all'inizio del turno del padrone, alla fine, o quando si usa.
const SCADENZE := {"guardia": "inizio", "vulnerabile": "inizio", "immobile": "fine", "furia": "uso", "lento": "fine", "potenza": "fine"}

var cat: Dictionary


func _init(catalogo: Dictionary) -> void:
	cat = catalogo


# ───────────────────────── preparazione ─────────────────────────

func _porte_iniziali(m: Dictionary) -> Array:
	var out = []
	for _i in m.get("porte", []).size():
		out.append(false)  # le porte cominciano aperte
	return out


func nuova_partita(cfg: Dictionary) -> Dictionary:
	var reg = REGOLE_BASE.duplicate()
	var extra = cfg.get("regole", {})
	for k in extra:
		reg[k] = extra[k]
	var m = Contenuti.mappa(cat, str(cfg["mappa"]))
	var s = {
		"v": 1, "rng": (int(cfg.get("seme", 1)) * 7919 + 17) & 0x7fffffff, "regole": reg, "mappa": cfg["mappa"],
		"porte": _porte_iniziali(m),
		"giocatori": [], "pedine": [], "carte": {}, "turno": {"g": 0, "azioni": 0, "n": 0},
		"attesa": {}, "pila": [], "comb": {}, "diario": [], "nd": 0, "segn": {}, "segn_pronto": false, "vincitore": -1, "fine": "", "seq": 0,
		"stat": {"azioni": {}, "carte": {}, "danni": [], "fatica": 0},
	}
	var nc = 0
	var lista = cfg["giocatori"]
	for i in lista.size():
		var cg = lista[i]
		var cd = Contenuti.comb(cat, str(cg["combattente"]))
		var g = {
			"nome": str(cg.get("nome", cd["nome"])), "squadra": int(cg.get("squadra", i)), "comb": cg["combattente"],
			"mazzo": [], "mano": [], "scarti": [], "fuori": false, "bot": int(cg.get("bot", -1)), "ia_b": bool(cg.get("ia_b", false)), "abil_usata": false,
			"postura": str(cd.get("postura_iniziale", "")), "ris": {},
		}
		for ab0 in cd.get("abilita", []):
			for kr in ab0.get("ris_inizio", {}):
				g["ris"][kr] = int(ab0["ris_inizio"][kr])
			if ab0.has("sciagure"):
				g["vaso"] = {"mazzo": range(ab0["sciagure"].size()).map(func(k): return k), "riv": [], "speranza": false}
				_mescola(s, g["vaso"]["mazzo"])
		for voce in cd["mazzo"]:
			for _k in int(voce["n"]):
				var id = "c%d" % nc
				nc += 1
				s["carte"][id] = voce["c"]
				g["mazzo"].append(id)
		_mescola(s, g["mazzo"])
		s["giocatori"].append(g)
		s["stat"]["danni"].append(0)
		var partenze = m["partenze"]
		var e = cd["eroe"]
		s["pedine"].append(_pedina(s, i, "eroe", e, cd, str(partenze[i % partenze.size()])))
		for gr in cd.get("gregari", []):
			for _k in int(gr.get("n", 1)):
				var pg = _pedina(s, i, "gregario", gr, cd, "")
				if bool(gr.get("riserva", false)):
					pg["riserva"] = true  # sta fuori dal tavolo finché una carta non lo evoca
					pg["ricicla"] = true  # se è sconfitto torna in riserva
				s["pedine"].append(pg)
	# in cima alla pila c'è ciò che si fa per primo
	s["pila"].append({"t": "inizio_partita"})
	for p in range(s["pedine"].size() - 1, -1, -1):
		if s["pedine"][p]["nodo"] == "" and not s["pedine"][p].get("riserva", false):
			s["pila"].append({"t": "schiera", "p": p})
	_nota(s, "Comincia il duello su %s." % m["nome"])
	_avanza(s)
	return s


func _pedina(s: Dictionary, g: int, tipo: String, d: Dictionary, cd: Dictionary, nodo: String) -> Dictionary:
	return {
		"id": s["pedine"].size(), "g": g, "tipo": tipo, "nome": str(d["nome"]), "pv": int(d["pv"]), "pvmax": int(d["pv"]),
		"mov": int(d.get("mov", cd.get("mov", 2))), "dist": bool(d.get("distanza", false)), "nodo": nodo, "stati": {},
		"rivela": bool(d.get("rivela_attacco", false)),
	}


# ───────────────────────── interfaccia pubblica ─────────────────────────

## Le scelte permesse in questo momento (vuoto se la partita è finita).
func opzioni(s: Dictionary) -> Array:
	return s["attesa"].get("opz", [])


func finita(s: Dictionary) -> bool:
	return int(s["vincitore"]) >= 0 or s["fine"] != ""


## Applica la scelta numero `i` di chi è in attesa. Rifiuta tutto il resto.
func applica(s: Dictionary, i: int) -> bool:
	var opz = opzioni(s)
	if finita(s) or i < 0 or i >= opz.size() or s["pila"].is_empty():
		return false
	var o = opz[i]
	var f = s["pila"].back()
	s["attesa"] = {}
	s["seq"] = int(s["seq"]) + 1
	_decidi(s, f, o)
	_avanza(s)
	return true


## Applica la prima scelta uguale a quella data (comoda per prove e tutorial). -1 se non c'è.
func trova(s: Dictionary, filtro: Dictionary) -> int:
	var opz = opzioni(s)
	for i in opz.size():
		var ok = true
		for k in filtro:
			var v = opz[i].get(k)
			if k == "def":
				v = s["carte"].get(str(opz[i].get("c", "")), "")
			elif k == "btipo":
				v = s["pedine"][int(opz[i]["b"])]["tipo"] if opz[i].has("b") else ""
			if str(v) != str(filtro[k]):
				ok = false
				break
		if ok:
			return i
	return -1


func def_carta(s: Dictionary, cid: String) -> Dictionary:
	return cat["carte"].get(str(s["carte"].get(cid, "")), {})


func def_comb(s: Dictionary, g: int) -> Dictionary:
	return Contenuti.comb(cat, str(s["giocatori"][g]["comb"]))


func mappa(s: Dictionary) -> Dictionary:
	return Contenuti.mappa(cat, str(s["mappa"]))


## Lo stato come lo può vedere il giocatore `g` (-1 = spettatore o TV): niente mani altrui,
## niente ordine dei mazzi, niente carta d'attacco ancora coperta.
func vista(s: Dictionary, g: int) -> Dictionary:
	var v = s.duplicate(true)
	v.erase("pila")
	v.erase("rng")
	var visibili = {}
	for j in v["giocatori"].size():
		var gj = v["giocatori"][j]
		gj["mazzo_n"] = gj["mazzo"].size()
		gj["mano_n"] = gj["mano"].size()
		gj["mazzo"] = []
		if j != g:
			gj["mano"] = []
		for c in gj["mano"]:
			visibili[c] = true
		for c in gj["scarti"]:
			visibili[c] = true
	var cb = v["comb"]
	if not cb.is_empty():
		if cb.get("svelato", false) or int(s["pedine"][int(cb["att"])]["g"]) == g:
			visibili[cb["ca"]] = true
		else:
			cb["ca"] = "?"
		if str(cb.get("cd", "")) != "":
			if cb.get("svelato", false) or int(s["pedine"][int(cb["dif"])]["g"]) == g:
				visibili[cb["cd"]] = true
			else:
				cb["cd"] = "?"
	var att0 = v["attesa"]
	if not att0.is_empty() and int(att0["g"]) == g:
		for o in att0.get("opz", []):
			if o.has("s"):
				visibili[o["s"]] = true
	var carte = {}
	for c in visibili:
		carte[c] = s["carte"][c]
	v["carte"] = carte
	if not v["attesa"].is_empty() and int(v["attesa"]["g"]) != g:
		v["attesa"] = {"g": v["attesa"]["g"], "tipo": v["attesa"]["tipo"], "msg": v["attesa"].get("msg", "")}
	return v


## Copia dello stato in cui tutto ciò che `g` non può sapere viene rimescolato a caso:
## le mani e i mazzi altrui, l'ordine del proprio mazzo, la carta d'attacco coperta.
## L'IA ragiona solo su copie fatte così, quindi non può sbirciare.
func determinizza(s: Dictionary, g: int, seme: int) -> Dictionary:
	var d = s.duplicate(true)
	d["rng"] = (seme * 2654435 + 977) & 0x7fffffff
	var cb = d["comb"]
	var coperta = ""
	if not cb.is_empty() and not cb.get("svelato", false) and int(d["pedine"][int(cb["att"])]["g"]) != g:
		coperta = str(cb["ca"])
	for j in d["giocatori"].size():
		var gj = d["giocatori"][j]
		if j == g:
			_mescola(d, gj["mazzo"])
			continue
		var n = gj["mano"].size()
		var pozzo = gj["mano"] + gj["mazzo"]
		if coperta != "" and int(d["pedine"][int(cb["att"])]["g"]) == j:
			pozzo.append(coperta)
			_mescola(d, pozzo)
			var att = d["pedine"][int(cb["att"])]
			var scelta = -1
			for k in pozzo.size():
				var cdx = cat["carte"][d["carte"][pozzo[k]]]
				if cdx["tipo"] in ["attacco", "versatile"] and _usabile(cdx, att) \
						and (not cb.has("rivelato") or int(cdx.get("val", 0)) == int(cb["rivelato"])):
					scelta = k
					break
			if scelta < 0:
				scelta = pozzo.find(coperta)
			cb["ca"] = pozzo[scelta]
			pozzo.remove_at(scelta)
		else:
			_mescola(d, pozzo)
		gj["mano"] = pozzo.slice(0, n)
		gj["mazzo"] = pozzo.slice(n)
	return d


# ───────────────────────── geometria della mappa ─────────────────────────

func vicini(s: Dictionary, nodo: String) -> Array:
	var nodi = mappa(s)["nodi"]
	if not nodi.has(nodo):
		return []
	var v = nodi[nodo].get("vicini", [])
	var ch = s.get("porte", [])
	if ch.has(true):
		var porte = mappa(s).get("porte", [])
		var out = []
		for x in v:
			if not _porta_chiusa_fra(s, porte, nodo, str(x)):
				out.append(x)
		return out
	return v


## Vero se fra i due spazi c'è una porta chiusa (Heorot): il collegamento non esiste più.
func _porta_chiusa_fra(s: Dictionary, porte: Array, a: String, b: String) -> bool:
	var ch = s.get("porte", [])
	for i in porte.size():
		if i < ch.size() and bool(ch[i]):
			var pa = str(porte[i]["a"])
			var pb = str(porte[i]["b"])
			if (pa == a and pb == b) or (pa == b and pb == a):
				return true
	return false


## Distanza ignorando le porte chiuse (serve per le zone spezzate dalle porte).
func _distanza_aperta(s: Dictionary, a: String, b: String) -> int:
	var nodi = mappa(s)["nodi"]
	var visti = {a: 0}
	var coda = [a]
	while not coda.is_empty():
		var n = coda.pop_front()
		for v in nodi[n].get("vicini", []):
			if not visti.has(v):
				visti[v] = int(visti[n]) + 1
				if v == b:
					return visti[v]
				coda.append(v)
	return 99


## Vicini verso cui ci si può muovere: i sentieri a senso unico si percorrono solo nel verso della freccia.
func vicini_mov(s: Dictionary, nodo: String) -> Array:
	var su = mappa(s).get("sensi_unici", [])
	if su.is_empty():
		return vicini(s, nodo)
	var out = []
	for v in vicini(s, nodo):
		var vietato = false
		for c in su:
			if str(c[0]) == str(v) and str(c[1]) == nodo:
				vietato = true
		if not vietato:
			out.append(v)
	return out


## Porte di Heorot: chiudere è gratis, aprire costa 1 spazio di movimento; solo durante una manovra.
## Al massimo 3 porte chiuse alla volta (i 3 segnalini).
func _opzioni_porte(s: Dictionary, f: Dictionary, g: int) -> Array:
	var out = []
	var porte = mappa(s).get("porte", [])
	if porte.is_empty():
		return out
	var ch = s["porte"]
	var n_chiuse = 0
	for x in ch:
		if bool(x):
			n_chiuse += 1
	for i in porte.size():
		var a = str(porte[i]["a"])
		var b = str(porte[i]["b"])
		for p in s["pedine"]:
			if int(p["g"]) != g or not viva(p) or p["stati"].has("immobile"):
				continue
			if str(p["nodo"]) != a and str(p["nodo"]) != b:
				continue
			if not bool(ch[i]):
				if n_chiuse < 3:
					out.append({"t": "chiudi_porta", "porta": i})
					break
			elif not int(p["id"]) in f["mossi"]:
				var passi = _mov_di(s, p) + int(f["bonus"]) - _stato(p, "lento") - int(f.get("spesa", {}).get(str(p["id"]), 0))
				if passi >= 1:
					out.append({"t": "apri_porta", "porta": i, "chi": int(p["id"])})
					break
	return out


func occupante(s: Dictionary, nodo: String) -> int:
	for p in s["pedine"]:
		if p["nodo"] == nodo and int(p["pv"]) > 0:
			return int(p["id"])
	return -1


func stessa_zona(s: Dictionary, a: String, b: String) -> bool:
	var nodi = mappa(s)["nodi"]
	for z in nodi[a]["zone"]:
		if z in nodi[b]["zone"]:
			# una porta chiusa sul percorso più breve spezza la zona
			if s.get("porte", []).has(true) and a != b and distanza(s, a, b) > _distanza_aperta(s, a, b):
				return false
			return true
	return false


func adiacenti(s: Dictionary, a: String, b: String) -> bool:
	return b in vicini(s, a)


func nemici(s: Dictionary, a: int, b: int) -> bool:
	return int(s["giocatori"][a]["squadra"]) != int(s["giocatori"][b]["squadra"])


func viva(p: Dictionary) -> bool:
	return int(p["pv"]) > 0 and p["nodo"] != ""


func puo_attaccare(s: Dictionary, a: Dictionary, b: Dictionary) -> bool:
	if not viva(a) or not viva(b) or not nemici(s, int(a["g"]), int(b["g"])):
		return false
	if adiacenti(s, a["nodo"], b["nodo"]):
		return true
	if bool(a["dist"]) and stessa_zona(s, a["nodo"], b["nodo"]):
		return true
	if a["tipo"] == "eroe":
		var gg = int(a["g"])
		for ab in def_comb(s, gg).get("abilita", []):
			if ab.has("portata") and (str(ab.get("postura", "")) == "" or str(ab["postura"]) == str(s["giocatori"][gg].get("postura", ""))):
				if distanza(s, str(a["nodo"]), str(b["nodo"])) <= int(ab["portata"]):
					return true
	return false


## Distanza in passi fra due nodi (99 se non collegati).
func distanza(s: Dictionary, a: String, b: String) -> int:
	if a == b:
		return 0
	var visti = {a: 0}
	var coda = [a]
	while not coda.is_empty():
		var n = coda.pop_front()
		for v in vicini(s, n):
			if not visti.has(v):
				visti[v] = int(visti[n]) + 1
				if v == b:
					return visti[v]
				coda.append(v)
	return 99


## Nodi liberi raggiungibili: si passa attraverso gli alleati, mai attraverso i nemici.
func raggiungibili(s: Dictionary, pid: int, passi: int, per_g: int = -1) -> Array:
	var p = s["pedine"][pid]
	var chi = int(p["g"]) if per_g < 0 else per_g
	var visti = {p["nodo"]: 0}
	var coda = [p["nodo"]]
	var out = []
	var attraversa = bool(s.get("_attr_forza", false))  # alcuni eroi (Buffy) passano attraverso i nemici
	var salto = ""  # segnalini fra i quali ci si muove come se fossero adiacenti (nebbia)
	if p["tipo"] == "eroe" and int(p["g"]) >= 0:
		for ab in def_comb(s, int(p["g"])).get("abilita", []):
			if bool(ab.get("attraversa", false)):
				attraversa = true
			if ab.has("salto_segnalini"):
				salto = str(ab["salto_segnalini"])
	while not coda.is_empty():
		var n = coda.pop_front()
		if int(visti[n]) >= passi:
			continue
		var vic_n = vicini_mov(s, n)
		if salto != "" and segn_ha(s, salto, n):
			vic_n = vic_n.duplicate()
			for fn in s["segn"][salto]:
				if fn != n and not (fn in vic_n):
					vic_n.append(fn)
		for v in vic_n:
			if visti.has(v):
				continue
			var o = occupante(s, v)
			if o >= 0 and o != pid and nemici(s, int(p["g"]), int(s["pedine"][o]["g"])) and per_g < 0 and not attraversa:
				continue
			if o >= 0 and per_g >= 0:
				continue
			visti[v] = int(visti[n]) + 1
			coda.append(v)
			if o < 0:
				out.append(v)
	if chi < 0:
		return []
	return out


# ───────────────────────── ciclo principale ─────────────────────────

func _avanza(s: Dictionary) -> void:
	var guardia = 0
	while s["attesa"].is_empty() and not finita(s) and not s["pila"].is_empty():
		guardia += 1
		if guardia > 5000:
			s["fine"] = "errore"
			_nota(s, "Errore interno: sequenza di effetti senza fine.")
			return
		_passo(s)
	if finita(s):
		s["attesa"] = {}


func _chiedi(s: Dictionary, g: int, tipo: String, opz: Array, msg: String) -> void:
	s["attesa"] = {"g": g, "tipo": tipo, "opz": opz, "msg": msg}


func _passo(s: Dictionary) -> void:
	var f = s["pila"].back()
	match f["t"]:
		"schiera":
			var p = s["pedine"][int(f["p"])]
			var eroe = _eroe(s, int(p["g"]))
			var opz = []
			var nodi = mappa(s)["nodi"]
			if f.has("nodi"):
				for n in f["nodi"]:
					if occupante(s, n) < 0:
						opz.append({"t": "schiera", "p": int(f["p"]), "n": n})
				if opz.is_empty():
					s["pila"].pop_back()
					return
				_chiedi(s, int(f.get("chi", p["g"])), "schiera", opz, "Scegli lo spazio per %s." % p["nome"])
				return
			for n in nodi:
				if occupante(s, n) < 0 and stessa_zona(s, n, eroe["nodo"]):
					opz.append({"t": "schiera", "p": int(f["p"]), "n": n})
			if opz.is_empty():
				for n in nodi:
					if occupante(s, n) < 0:
						opz.append({"t": "schiera", "p": int(f["p"]), "n": n})
			_chiedi(s, int(p["g"]), "schiera", opz, "Schiera %s nella zona del tuo eroe." % p["nome"])
		"inizio_partita":
			s["pila"].pop_back()
			for g in s["giocatori"].size():
				for ab in def_comb(s, g).get("abilita", []):
					if ab.has("mano_inizio_carta"):
						var gi = s["giocatori"][g]
						for ci in gi["mazzo"].size():
							if str(gi["mazzo"][ci]).ends_with(str(ab["mano_inizio_carta"])):
								gi["mano"].append(gi["mazzo"][ci])
								gi["mazzo"].remove_at(ci)
								_nota(s, "%s aggiunge una carta alla mano iniziale." % ab["nome"])
								break
				_pesca(s, g, _lim_mano(s, g, "mano_iniziale"), false)
			s["turno"] = {"g": 0, "azioni": 0, "n": 1}
			s["pila"].append({"t": "inizio_turno"})
		"inizio_turno":
			s["pila"].pop_back()
			var g = int(s["turno"]["g"])
			s["turno"]["azioni"] = int(s["regole"]["azioni_per_turno"])
			# memoria del turno: da dove parte ogni pedina, manovre fatte, combattimenti vinti, divieti
			var partenze = {}
			for q in s["pedine"]:
				partenze[str(q["id"])] = str(q["nodo"])
			s["turno"]["partenze"] = partenze
			s["turno"]["manovre"] = 0
			s["turno"]["vinti"] = {}
			s["turno"]["att_pid"] = {}
			s["turno"]["fermi"] = false
			s["turno"]["no_pesca"] = []
			s["turno"]["usati"] = {}
			s["giocatori"][g]["abil_usata"] = false
			_scadi(s, g, "inizio")
			_segn_inizio(s)
			_nota(s, "Turno di %s." % s["giocatori"][g]["nome"])
			s["pila"].append({"t": "azione"})
			if bool(s["giocatori"][g].get("resur", false)):
				_resurrezione(s, g)
			_innesca(s, g, "inizio_turno", {})
		"azione":
			var g = int(s["turno"]["g"])
			if int(s["turno"]["azioni"]) <= 0:
				s["pila"].pop_back()
				s["pila"].append({"t": "fine_turno", "passo": 0})
				return
			_chiedi(s, g, "azione", _opz_azione(s, g), "Scegli un'azione (%d rimaste)." % int(s["turno"]["azioni"]))
		"potenzia":
			var g = int(f["g"])
			var opz = [{"t": "no"}]
			var visti = {}
			for c in s["giocatori"][g]["mano"]:
				var d = s["carte"][c]
				if not visti.has(d) and int(cat["carte"][d].get("slancio", 0)) > 0:
					visti[d] = true
					opz.append({"t": "potenzia", "c": c})
			if opz.size() == 1:
				s["pila"].pop_back()
				return
			_chiedi(s, g, "potenzia", opz, "Vuoi scartare una carta per muoverti di più?")
		"mov":
			var g = int(f["g"])
			var opz = [{"t": "fine_mov"}]
			for p in ([] if _fermi(s) else s["pedine"]):
				if int(p["g"]) != g or not viva(p) or int(p["id"]) in f["mossi"] or p["stati"].has("immobile"):
					continue
				var passi = max(0, (4 if int(f.get("fuoco", -1)) == int(p["id"]) else _mov_di(s, p)) + int(f["bonus"]) - _stato(p, "lento") - int(f.get("spesa", {}).get(str(p["id"]), 0)))
				s["_attr_forza"] = int(f.get("fuoco", -1)) == int(p["id"])
				for n in raggiungibili(s, int(p["id"]), passi):
					opz.append({"t": "sposta", "p": int(p["id"]), "n": n})
				s["_attr_forza"] = false
			opz.append_array(_opzioni_porte(s, f, g))
			if not f.has("fuoco"):
				for p in s["pedine"]:
					if int(p["g"]) == g and p["tipo"] == "eroe" and viva(p) and int(p["id"]) not in f["mossi"] and _ris(s, g, "fuoco") >= 1 and _ha_flag(s, g, "fuoco_infernale"):
						opz.append({"t": "fuoco_infernale", "chi": int(p["id"])})
			if opz.size() == 1:
				s["pila"].pop_back()
				return
			_chiedi(s, g, "mov", opz, "Muovi i tuoi combattenti, poi conferma.")
		"difesa":
			var cb = s["comb"]
			var dif = s["pedine"][int(cb["dif"])]
			var g = int(dif["g"])
			var opz = [{"t": "nessuna"}]
			var visti = {}
			for c in s["giocatori"][g]["mano"]:
				var d = s["carte"][c]
				var cdx = cat["carte"][d]
				var come_dif = cdx["tipo"] in ["difesa", "versatile"]
				if not come_dif and cdx["tipo"] == "attacco" and str(cdx.get("difesa_se", "")) != "":
					come_dif = _cestino_ha(s, g, str(cdx["difesa_se"]), "")
				if not visti.has(d) and come_dif and _usabile(cdx, dif):
					visti[d] = true
					opz.append({"t": "difendi", "c": c})
			var msg = "%s attacca %s: scegli la difesa." % [s["pedine"][int(cb["att"])]["nome"], dif["nome"]]
			if bool(dif.get("rivela", false)):
				# l'attaccante deve dichiarare il valore stampato della sua carta prima della difesa
				cb["rivelato"] = int(def_carta(s, cb["ca"]).get("val", 0))
				msg = "%s attacca %s con una carta di valore %d: scegli la difesa." % [s["pedine"][int(cb["att"])]["nome"], dif["nome"], int(cb["rivelato"])]
			_chiedi(s, g, "difesa", opz, msg)
		"risolvi":
			_risolvi(s, f)
		"fx":
			_fx(s, f)
		"scarta":
			var g = int(f["g"])
			var mano = s["giocatori"][g]["mano"]
			if int(f["n"]) <= 0 or mano.is_empty():
				s["pila"].pop_back()
				return
			var opz = []
			var visti = {}
			for c in mano:
				if not visti.has(s["carte"][c]):
					visti[s["carte"][c]] = true
					opz.append({"t": "scarta", "c": c})
			_chiedi(s, g, "scarta", opz, "Scarta una carta (ancora %d)." % int(f["n"]))
		"sposta_fx":
			var pid = int(f["p"])
			var p = s["pedine"][pid]
			if not viva(p):
				s["pila"].pop_back()
				return
			var opz = [{"t": "resta"}]
			var mio = int(p["g"]) == int(f["g"])
			var arrivi = []
			if _fermi(s):
				arrivi = []
			elif bool(f.get("esatto", false)):
				arrivi = _esatti(s, pid, int(f["n"]), bool(f.get("attraversa", false)))
				if not arrivi.is_empty():
					opz = []
			else:
				arrivi = raggiungibili(s, pid, int(f["n"]), -1 if mio else int(f["g"]))
			for n in arrivi:
				opz.append({"t": "sposta", "p": pid, "n": n})
			if opz.size() == 1:
				s["pila"].pop_back()
				return
			_chiedi(s, int(f["g"]), "sposta_fx", opz, "Sposta %s fino a %d passi." % [p["nome"], int(f["n"])])
		"facolt":
			_chiedi(s, int(f["ctx"]["g"]), "facolt", [{"t": "si"}, {"t": "no_fx"}], str(f.get("msg", "Vuoi applicare l'effetto?")))
		"potenzia_att":
			var g = int(f["g"])
			var opz = [{"t": "no_potenzia"}]
			var visti = {}
			for c in ([] if bool(f.get("solo_cieco", false)) else s["giocatori"][g]["mano"]):
				var d = s["carte"][c]
				if not visti.has(d):
					visti[d] = true
					opz.append({"t": "potenzia_att", "c": c})
			if s["giocatori"][g]["mano"].size() <= 2 and not s["giocatori"][g]["mazzo"].is_empty():
				for ab_ in def_comb(s, g).get("abilita", []):
					if ab_.has("scatto_cieco"):
						opz.append({"t": "potenzia_cieco"})
			if opz.size() == 1:
				s["pila"].pop_back()
				return
			_chiedi(s, g, "potenzia_att", opz, "Vuoi potenziare la difesa?" if str(f.get("lato", "a")) == "d" else "Vuoi potenziare l'attacco scartando una carta?")
		"scegli_scarto":
			var g = int(f["g"])
			var opz = []
			var visti = {}
			for c in s["giocatori"][g]["scarti"]:
				var d = s["carte"][c]
				var nm = str(cat["carte"][d].get("nome", ""))
				if visti.has(d) or (str(f.get("filtro", "")) != "" and not nm.to_lower().begins_with(str(f["filtro"]).to_lower())):
					continue
				visti[d] = true
				opz.append({"t": "scarto", "s": c})
			if opz.is_empty():
				s["pila"].pop_back()
				return
			_chiedi(s, g, "scegli_scarto", opz, "Scegli una carta dai tuoi scarti.")
		"scegli_fx":
			var usati = s["turno"].get("usati", {}).get(str(f["chiave"]), [])
			var opz = []
			for k in f["opzioni"].size():
				var ok2 = f["opzioni"][k]
				if k in usati:
					continue
				if ok2.has("se") and not _cond(s, ok2["se"], f["ctx"]):
					continue
				if ok2.has("costo") and _ris(s, int(f["g"]), str(ok2["costo"]["risorsa"])) < int(ok2["costo"]["n"]):
					continue
				opz.append({"t": "effetto", "i": k, "nome": str(ok2["nome"])})
			if opz.is_empty():
				s["pila"].pop_back()
				return
			if bool(f.get("opzionale", false)):
				opz.append({"t": "no"})
			_chiedi(s, int(f["g"]), "scegli_fx", opz, str(f.get("msg", "Scegli un effetto.")))
		"vaso":
			var gv = int(f["g"])
			var V = s["giocatori"][gv]["vaso"]
			if int(f["fase"]) == 0:
				f["fase"] = 1
				var ix = int(V["mazzo"].pop_back())
				V["riv"].append(ix)
				V["speranza"] = false
				var sc = _sciagure(s, gv)[ix]
				_nota(s, "Vaso di Pandora: %s." % str(sc["nome"]))
				_spingi_fx(s, sc.get("fx", []), f["ctx"])
				return
			var piume = 0
			for ix2 in V["riv"]:
				piume += int(_sciagure(s, gv)[ix2].get("piume", 0))
			if piume >= 3:
				s["pila"].pop_back()
				var dv = V["riv"].size()
				_nota(s, "Tre piume: Pandora subisce %d danni." % dv)
				_danno(s, int(_eroe(s, gv)["id"]), dv, -1)
				return
			if V["mazzo"].is_empty():
				s["pila"].pop_back()
				return
			var mv = "Aprire un'altra sciagura? (piume %d su 3)" % piume
			if bool(V["speranza"]):
				mv += " In cima c'è: %s." % str(_sciagure(s, gv)[int(V["mazzo"].back())]["nome"])
			_chiedi(s, gv, "vaso", [{"t": "vaso_si"}, {"t": "vaso_no"}], mv)
		"riscatto":
			var bbr = int(f["bb"])
			var pagante = int(f["g"])
			if _tesoro(s, bbr) < int(f["n"]) or pagante < 0:
				s["pila"].pop_back()
				_spingi_fx(s, f["fai"], f["ctx"], str(f.get("lato", "")))
				return
			_chiedi(s, pagante, "riscatto", [{"t": "paga_riscatto"}, {"t": "no_riscatto"}], "Pagare %d dobloni a Barbanera per evitare l'effetto?" % int(f["n"]))
		"scudo":
			var opz_sc = [{"t": "scudo_no"}]
			for k in range(1, int(f["max"]) + 1):
				opz_sc.append({"t": "scudo_k", "k": k})
			_chiedi(s, int(s["pedine"][int(f["p"])]["g"]), "scudo", opz_sc, "Assegnare danni agli Arcieri al posto di Yennenga?")
		"scegli_nodo":
			var opz = []
			for n in f["nodi"]:
				opz.append({"t": "nodo_segn", "n": n})
			_chiedi(s, int(f["g"]), "scegli_nodo", opz, "Scegli lo spazio per il segnalino %s." % str(f["tipo"]))
		"spendi_quanti":
			var gq = int(f["g"])
			var opz = []
			for k in range(1, _ris(s, gq, str(f["risorsa"])) + 1):
				opz.append({"t": "quanti", "n": k})
			opz.append({"t": "no"})
			_chiedi(s, gq, "spendi_quanti", opz, "Quanto %s vuoi spendere?" % str(f["risorsa"]))
		"lancia":
			var opz = []
			var viste = {}
			for c in s["giocatori"][int(f["g"])]["mano"]:
				var d = s["carte"][c]
				if viste.has(d):
					continue
				viste[d] = true
				opz.append({"t": "lancia_carta", "s": c})
			if opz.is_empty():
				s["pila"].pop_back()
				return
			opz.append({"t": "no"})
			_chiedi(s, int(f["g"]), "lancia", opz, "Scarta una carta per infliggere danni pari al suo valore SCATTO?")
		"inventivo":
			var gi = int(f["g"])
			if int(f["fase"]) == 0:
				_chiedi(s, gi, "inventivo", [{"t": "inv_no"}, {"t": "inv_si"}], "Inventivo: peschi 1 carta in più (poi ne metti una in fondo al mazzo)?")
			else:
				var opzi = []
				var vistei = {}
				for c in s["giocatori"][gi]["mano"]:
					if not vistei.has(s["carte"][c]):
						vistei[s["carte"][c]] = true
						opzi.append({"t": "inv_fondo", "c": c})
				if opzi.is_empty():
					s["pila"].pop_back()
					return
				_chiedi(s, gi, "inventivo", opzi, "Metti una carta della tua mano in fondo al mazzo.")
		"resur":
			var ir = int(f["i"])
			if ir >= f["pids"].size():
				s["pila"].pop_back()
				return
			var pr = s["pedine"][int(f["pids"][ir])]
			var nodir = mappa(s)["nodi"]
			var opzr = []
			var altre = []
			for n in nodir:
				if occupante(s, n) >= 0:
					continue
				var libera = true
				for z in nodir[n]["zone"]:
					if z in f["zone"]:
						libera = false
				if libera:
					opzr.append({"t": "resur_pone", "p": int(pr["id"]), "n": n})
				else:
					altre.append({"t": "resur_pone", "p": int(pr["id"]), "n": n})
			if opzr.is_empty():
				opzr = altre
			if opzr.is_empty():
				f["i"] = ir + 1
				return
			_chiedi(s, int(f["g"]), "resur", opzr, "Rimetti %s sul tabellone, in una zona diversa dalle altre." % pr["nome"])
		"forza":
			var dfz = s["pedine"][int(s["comb"]["dif"])]
			var opzf = []
			var vistef = {}
			for c in s["giocatori"][int(f["da"])]["mano"]:
				var dz = s["carte"][c]
				var cdz = cat["carte"][dz]
				if not vistef.has(dz) and cdz["tipo"] in ["difesa", "versatile"] and _usabile(cdz, dfz):
					vistef[dz] = true
					opzf.append({"t": "forza_carta", "s": c})
			if opzf.is_empty():
				s["pila"].pop_back()
				return
			_chiedi(s, int(f["g"]), "forza", opzf, "Guarda la mano dell'avversario: scegli la carta che deve giocare in difesa.")
		"cima":
			var gc = int(f["g"])
			if int(f["fase"]) == 0:
				var opzc = []
				for j in s["giocatori"].size():
					if not s["giocatori"][j]["mazzo"].is_empty():
						opzc.append({"t": "cima_di", "j": j})
				if opzc.is_empty():
					s["pila"].pop_back()
					return
				if opzc.size() == 1:
					f["fase"] = 1
					f["j"] = int(opzc[0]["j"])
					return
				_chiedi(s, gc, "cima", opzc, "Di quale mazzo guardi la prima carta?")
			else:
				var mz = s["giocatori"][int(f["j"])]["mazzo"]
				if mz.is_empty():
					s["pila"].pop_back()
					return
				_chiedi(s, gc, "cima", [{"t": "cima_resta", "s": mz[mz.size() - 1]}, {"t": "cima_fondo", "s": mz[mz.size() - 1]}], "Prima carta del mazzo: la lasci o la metti in fondo?")
		"guarda":
			var da = int(f["da"])
			var opz = []
			var viste = {}
			for c in s["giocatori"][da]["mano"]:
				var d = s["carte"][c]
				if viste.has(d):
					continue
				viste[d] = true
				opz.append({"t": "vedi_scarta" if bool(f.get("scarta", false)) else "vedi", "s": c})
			if opz.is_empty():
				s["pila"].pop_back()
				return
			_chiedi(s, int(f["g"]), "guarda", opz, "Mano dell'avversario: scegli la carta che scarta." if bool(f.get("scarta", false)) else "Mano dell'avversario: tocca una carta per chiudere.")
		"bersaglio":
			var opz = []
			for pid in f["cand"]:
				opz.append({"t": "bersaglio", "b": int(pid)})
			_chiedi(s, int(f["ctx"]["g"]), "bersaglio", opz, "Scegli il bersaglio.")
		"fine_turno":
			_fine_turno(s, f)
		_:
			s["pila"].pop_back()


func _decidi(s: Dictionary, f: Dictionary, o: Dictionary) -> void:
	match o["t"]:
		"schiera":
			s["pila"].pop_back()
			var ps = s["pedine"][int(o["p"])]
			var prima_nodo = str(ps["nodo"])
			ps["nodo"] = o["n"]
			if ps.get("riserva", false):
				ps["riserva"] = false
				ps["pv"] = int(ps["pvmax"])
				_nota(s, "%s entra in campo." % ps["nome"], {"k": "mov", "p": int(o["p"]), "n": o["n"]})
			if int(f.get("lascia", -1)) >= 0:
				var q = s["pedine"][int(f["lascia"])]
				q["nodo"] = prima_nodo
				q["riserva"] = false
				q["pv"] = int(q["pvmax"])
				_nota(s, "%s entra in campo." % q["nome"], {"k": "mov", "p": int(f["lascia"]), "n": prima_nodo})
		"manovra":
			var g = int(s["turno"]["g"])
			s["turno"]["azioni"] = int(s["turno"]["azioni"]) - 1
			_conta(s, "manovra")
			s["turno"]["manovre"] = int(s["turno"].get("manovre", 0)) + 1
			_nota(s, "%s manovra." % s["giocatori"][g]["nome"])
			var extra_pesca = 0
			for ab_m in def_comb(s, g).get("abilita", []):
				if ab_m.has("pesca_extra_manovra") and str(s["giocatori"][g].get("postura", "")) == str(ab_m["pesca_extra_manovra"]):
					extra_pesca += 1
			_pesca(s, g, int(s["regole"]["pesca_manovra"]) + extra_pesca, true)
			s["pila"].append({"t": "mov", "g": g, "bonus": _bonus_mov(s, g), "mossi": []})
			s["pila"].append({"t": "potenzia", "g": g})
			if _ha_flag(s, g, "inventivo") and not s["giocatori"][g]["mazzo"].is_empty():
				s["pila"].append({"t": "inventivo", "g": g, "fase": 0})
		"potenzia":
			s["pila"].pop_back()
			var g = int(f["g"])
			var d = def_carta(s, o["c"])
			_scarta(s, g, o["c"])
			for fr in s["pila"]:
				if fr["t"] == "mov":
					fr["bonus"] = int(d.get("slancio", 0))
			_nota(s, "%s scarta %s: +%d al movimento." % [s["giocatori"][g]["nome"], d["nome"], int(d.get("slancio", 0))])
			_innesca(s, g, "scatto", {})
		"no":
			s["pila"].pop_back()
		"sposta":
			var p = s["pedine"][int(o["p"])]
			var nodo_prima = str(p["nodo"])
			p["nodo"] = o["n"]
			_opportunita(s, p, nodo_prima)
			if f["t"] == "mov":
				f["mossi"].append(int(o["p"]))
				if int(f.get("fuoco", -1)) == int(o["p"]):
					_danno_attraversati(s, {"g": int(f["g"]), "danno_att": 1, "tutti": true}, nodo_prima, str(o["n"]))
			else:
				s["pila"].pop_back()
				if int(f.get("danno_att", 0)) > 0:
					_danno_attraversati(s, f, nodo_prima, str(o["n"]))
			_nota(s, "%s si sposta." % p["nome"], {"k": "mov", "p": int(o["p"]), "n": o["n"]})
		"fuoco_infernale":
			f["fuoco"] = int(o["chi"])
			_ris_aggiungi(s, int(f["g"]), "fuoco", -1)
			_nota(s, "%s spende 1 Fuoco infernale." % s["pedine"][int(o["chi"])]["nome"])
		"chiudi_porta":
			s["porte"][int(o["porta"])] = true
			_nota(s, "%s chiude una porta." % s["giocatori"][int(f["g"])]["nome"], {"k": "porta", "porta": int(o["porta"]), "chiusa": true})
		"apri_porta":
			s["porte"][int(o["porta"])] = false
			var sp = f.get("spesa", {})
			sp[str(o["chi"])] = int(sp.get(str(o["chi"]), 0)) + 1
			f["spesa"] = sp
			_nota(s, "%s apre una porta (1 spazio di movimento)." % s["pedine"][int(o["chi"])]["nome"], {"k": "porta", "porta": int(o["porta"]), "chiusa": false})
		"fine_mov", "resta":
			s["pila"].pop_back()
			if f["t"] == "mov":
				_innesca(s, int(f["g"]), "dopo_manovra", {})
		"attacco":
			var g = int(s["turno"]["g"])
			s["turno"]["azioni"] = int(s["turno"]["azioni"]) - 1
			_conta(s, "attacco")
			var ap_ = s["turno"].get("att_pid", {})
			ap_[str(o["p"])] = int(ap_.get(str(o["p"]), 0)) + 1
			s["turno"]["att_pid"] = ap_
			s["giocatori"][g]["mano"].erase(o["c"])
			s["comb"] = {"att": int(o["p"]), "dif": int(o["b"]), "ca": o["c"], "cd": "", "va": 0, "vd": 0,
				"annulla_a": false, "annulla_d": false, "danno": 0, "vinto": "", "svelato": false}
			_nota(s, "%s attacca %s." % [s["pedine"][int(o["p"])]["nome"], s["pedine"][int(o["b"])]["nome"]],
				{"k": "att", "p": int(o["p"]), "b": int(o["b"])})
			s["pila"].append({"t": "risolvi", "passo": 0})
			s["pila"].append({"t": "difesa"})
		"difendi", "nessuna":
			s["pila"].pop_back()
			if o["t"] == "difendi":
				var g = int(s["pedine"][int(s["comb"]["dif"])]["g"])
				s["giocatori"][g]["mano"].erase(o["c"])
				s["comb"]["cd"] = o["c"]
		"strat":
			var g = int(s["turno"]["g"])
			s["turno"]["azioni"] = int(s["turno"]["azioni"]) - 1
			_conta(s, "stratagemma")
			var d = def_carta(s, o["c"])
			_conta_carta(s, s["carte"][o["c"]])
			if str(d.get("invenzione", "")) != "":
				s["giocatori"][g]["mano"].erase(o["c"])
				_metti_invenzione(s, g, o["c"])
			else:
				_scarta(s, g, o["c"])
			_nota(s, "%s gioca %s." % [s["pedine"][int(o["p"])]["nome"], d["nome"]], {"k": "carta", "c": s["carte"][o["c"]], "g": g})
			_innesca(s, g, "dopo_stratagemma", {"p": int(o["p"])})
			var ninv = _n_inv(s, g, "strat_azione")
			if ninv > 0:
				s["turno"]["azioni"] = int(s["turno"]["azioni"]) + ninv
				_nota(s, "Invenzione: %d azione in più." % ninv)
			_spingi_fx(s, _ops(d, "gioco"), {"g": g, "p": int(o["p"]), "avv": -1, "carta": o["c"]})
		"abilita":
			var g = int(s["turno"]["g"])
			var ab = def_comb(s, g)["abilita"][int(o["i"])]
			s["giocatori"][g]["abil_usata"] = true
			s["turno"]["azioni"] = int(s["turno"]["azioni"]) - int(ab.get("costo_azioni", 0))
			_conta(s, "abilita")
			_nota(s, "%s usa %s." % [s["giocatori"][g]["nome"], ab["nome"]])
			if int(ab.get("scarta", 0)) > 0:
				pass
			_spingi_fx(s, ab.get("fai", []), {"g": g, "p": int(_eroe(s, g)["id"]), "avv": -1, "carta": ""})
			if int(ab.get("scarta", 0)) > 0:
				s["pila"].append({"t": "scarta", "g": g, "n": int(ab["scarta"])})
		"scarta":
			f["n"] = int(f["n"]) - 1
			_scarta(s, int(f["g"]), o["c"])
		"si":
			s["pila"].pop_back()
			_spingi_fx(s, f["ops"], f["ctx"])
		"no_fx":
			s["pila"].pop_back()
		"potenzia_cieco":
			s["pila"].pop_back()
			var g = int(f["g"])
			var mz = s["giocatori"][g]["mazzo"]
			if not mz.is_empty():
				var cc = str(mz.back())
				mz.erase(cc)
				_scarta(s, g, cc)
				var dc = def_carta(s, cc)
				if not s["comb"].is_empty():
					_aggiungi_scatto(s, f, int(dc.get("slancio", 0)))
				_nota(s, "%s scatta alla cieca con %s: +%d." % [s["giocatori"][g]["nome"], dc["nome"], int(dc.get("slancio", 0))])
				_innesca(s, g, "scatto", {})
		"potenzia_att", "no_potenzia":
			s["pila"].pop_back()
			var g = int(f["g"])
			if o["t"] == "potenzia_att":
				var d = def_carta(s, o["c"])
				_scarta(s, g, o["c"])
				if not s["comb"].is_empty():
					_aggiungi_scatto(s, f, int(d.get("slancio", 0)))
				_nota(s, "%s potenzia l'attacco con %s: +%d." % [s["giocatori"][g]["nome"], d["nome"], int(d.get("slancio", 0))])
				_innesca(s, g, "scatto", {})
			elif bool(f.get("pesca_se_no", false)):
				_pesca(s, g, 1, true)
		"scarto":
			s["pila"].pop_back()
			var g = int(f["g"])
			var gg = s["giocatori"][g]
			gg["scarti"].erase(o["s"])
			if str(f.get("dove", "mano")) == "cima":
				gg["mazzo"].append(o["s"])
				_nota(s, "%s rimette %s in cima al mazzo." % [gg["nome"], def_carta(s, o["s"])["nome"]])
			elif str(f.get("dove", "mano")) == "mazzo":
				gg["mazzo"].append(o["s"])
				_mescola(s, gg["mazzo"])
				_nota(s, "%s rimescola %s nel mazzo." % [gg["nome"], def_carta(s, o["s"])["nome"]])
			else:
				gg["mano"].append(o["s"])
				_nota(s, "%s riprende %s dagli scarti." % [gg["nome"], def_carta(s, o["s"])["nome"]])
		"vaso_si":
			f["fase"] = 0
		"vaso_no":
			s["pila"].pop_back()
		"paga_riscatto":
			s["pila"].pop_back()
			var bb2 = int(f["bb"])
			_ris_aggiungi(s, bb2, "dobloni", int(f["n"]))
			if not s["comb"].is_empty():
				s["comb"]["dobl"] = int(s["comb"].get("dobl", 0)) + int(f["n"])
			_nota(s, "%s paga %d dobloni: l'effetto viene ignorato." % [s["giocatori"][int(f["g"])]["nome"], int(f["n"])])
		"no_riscatto":
			s["pila"].pop_back()
			_nota(s, "%s non paga: l'effetto si risolve." % s["giocatori"][int(f["g"])]["nome"])
			_spingi_fx(s, f["fai"], f["ctx"], str(f.get("lato", "")))
		"effetto":
			s["pila"].pop_back()
			var us = s["turno"].get("usati", {})
			var lst = us.get(str(f["chiave"]), [])
			lst.append(int(o["i"]))
			us[str(f["chiave"])] = lst
			s["turno"]["usati"] = us
			_nota(s, "%s sceglie: %s." % [s["giocatori"][int(f["g"])]["nome"], str(o["nome"])])
			var scelta_fx = f["opzioni"][int(o["i"])]
			if scelta_fx.has("costo"):
				_ris_aggiungi(s, int(f["g"]), str(scelta_fx["costo"]["risorsa"]), -int(scelta_fx["costo"]["n"]))
			_spingi_fx(s, scelta_fx["fai"], f["ctx"])
		"scudo_no", "scudo_k":
			s["pila"].pop_back()
			var ky = int(o.get("k", 0)) if o["t"] == "scudo_k" else 0
			var resto = int(f["n"]) - ky
			for qid in f["arc"]:
				while ky > 0 and viva(s["pedine"][qid]):
					_danno(s, int(qid), 1, int(f["da"]))
					ky -= 1
			var pe = s["pedine"][int(f["p"])]
			pe["_scudo_ok"] = true
			if resto > 0:
				_danno(s, int(f["p"]), resto, int(f["da"]))
			pe["_scudo_ok"] = false
		"nodo_segn":
			s["pila"].pop_back()
			_segn_metti(s, str(f["tipo"]), str(o["n"]))
			if str(f.get("riserva", "")) != "":
				_ris_aggiungi(s, int(f["g"]), str(f["riserva"]), -1)
		"quanti":
			s["pila"].pop_back()
			var gq2 = int(f["g"])
			var kq = int(o["n"])
			_ris_aggiungi(s, gq2, str(f["risorsa"]), -kq)
			var ops_q = []
			for e in f["fai"]:
				var e2 = e.duplicate(true)
				e2["n"] = int(e2.get("n", 1)) * kq
				ops_q.append(e2)
			_spingi_fx(s, ops_q, f["ctx"])
		"lancia_carta":
			s["pila"].pop_back()
			var gl = int(f["g"])
			var dl = def_carta(s, o["s"])
			var dmg = int(dl.get("slancio", 0))
			_scarta(s, gl, o["s"])
			_nota(s, "%s scaglia %s: %d danni." % [s["giocatori"][gl]["nome"], dl["nome"], dmg])
			if dmg > 0:
				_spingi_fx(s, [{"op": "danno", "n": dmg, "a": "scelta_nemico_zona"}], f["ctx"])
		"inv_no":
			s["pila"].pop_back()
		"inv_si":
			_pesca(s, int(f["g"]), 1, true)
			f["fase"] = 1
		"inv_fondo":
			s["pila"].pop_back()
			s["giocatori"][int(f["g"])]["mano"].erase(o["c"])
			s["giocatori"][int(f["g"])]["mazzo"].push_front(o["c"])
			_nota(s, "%s mette una carta in fondo al mazzo." % s["giocatori"][int(f["g"])]["nome"])
		"resur_pone":
			var prr = s["pedine"][int(o["p"])]
			prr["nodo"] = o["n"]
			prr["resur"] = false
			for z in mappa(s)["nodi"][o["n"]]["zone"]:
				if not (z in f["zone"]):
					f["zone"].append(z)
			f["i"] = int(f["i"]) + 1
			_nota(s, "%s torna in campo." % prr["nome"], {"k": "mov", "p": int(o["p"]), "n": o["n"]})
		"forza_carta":
			s["pila"].pop_back()
			var cbz = s["comb"]
			var avz = int(f["da"])
			s["giocatori"][avz]["mano"].erase(o["s"])
			cbz["cd"] = o["s"]
			var dzz = def_carta(s, o["s"])
			cbz["vd"] = int(dzz.get("val", 0))
			var difz = s["pedine"][int(cbz["dif"])]
			var attz = s["pedine"][int(cbz["att"])]
			_nota(s, "%s costringe %s a difendersi con %s." % [s["giocatori"][int(f["g"])]["nome"], s["giocatori"][avz]["nome"], dzz["nome"]])
			_spingi_fx(s, _ops(dzz, "subito"), {"g": avz, "p": int(difz["id"]), "avv": int(attz["id"]), "carta": o["s"], "lato": "d"}, "d")
		"cima_di":
			f["j"] = int(o["j"])
			f["fase"] = 1
		"cima_resta":
			s["pila"].pop_back()
		"cima_fondo":
			s["pila"].pop_back()
			var mzo = s["giocatori"][int(f["j"])]["mazzo"]
			if not mzo.is_empty():
				mzo.push_front(mzo.pop_back())
				_nota(s, "La prima carta del mazzo di %s va in fondo." % s["giocatori"][int(f["j"])]["nome"])
		"vedi":
			s["pila"].pop_back()
		"vedi_scarta":
			s["pila"].pop_back()
			var da2 = int(f["da"])
			s["giocatori"][da2]["mano"].erase(o["s"])
			_nota(s, "%s costringe %s a scartare %s." % [s["giocatori"][int(f["g"])]["nome"], s["giocatori"][da2]["nome"], def_carta(s, o["s"])["nome"]])
			_scarta(s, da2, o["s"])
		"bersaglio":
			s["pila"].pop_back()
			var op = f["op"].duplicate(true)
			op["a"] = "pid:%d" % int(o["b"])
			_spingi_fx(s, [op], f["ctx"])


func _opz_azione(s: Dictionary, g: int) -> Array:
	var opz = [{"t": "manovra"}]
	var mano = s["giocatori"][g]["mano"]
	var visti = {}
	for c in mano:
		var d = s["carte"][c]
		if visti.has(d):
			continue
		visti[d] = true
		var cdx = cat["carte"][d]
		for p in s["pedine"]:
			if int(p["g"]) != g or not viva(p) or not _usabile(cdx, p):
				continue
			if cdx["tipo"] in ["attacco", "versatile"]:
				for b in s["pedine"]:
					if puo_attaccare(s, p, b):
						opz.append({"t": "attacco", "p": int(p["id"]), "b": int(b["id"]), "c": c})
			elif cdx["tipo"] == "stratagemma":
				opz.append({"t": "strat", "p": int(p["id"]), "c": c})
	var abil = def_comb(s, g).get("abilita", [])
	if not s["giocatori"][g]["abil_usata"] and viva(_eroe(s, g)):
		for i in abil.size():
			var ab = abil[i]
			if str(ab.get("quando", "")) == "attiva" and int(ab.get("costo_azioni", 0)) <= int(s["turno"]["azioni"]) \
					and mano.size() >= int(ab.get("scarta", 0)) and _cond(s, ab.get("se", {}), {"g": g, "p": int(_eroe(s, g)["id"]), "avv": -1}):
				opz.append({"t": "abilita", "i": i})
	return opz


func _usabile(cdx: Dictionary, p: Dictionary) -> bool:
	var chi = str(cdx.get("chi", "tutti"))
	return chi == "tutti" or chi == p["tipo"]


# ───────────────────────── combattimento ─────────────────────────

func _risolvi(s: Dictionary, f: Dictionary) -> void:
	var cb = s["comb"]
	var att = s["pedine"][int(cb["att"])]
	var dif = s["pedine"][int(cb["dif"])]
	var ga = int(att["g"])
	var gd = int(dif["g"])
	var da = def_carta(s, cb["ca"])
	var dd = def_carta(s, cb["cd"]) if str(cb["cd"]) != "" else {}
	var ctxa = {"g": ga, "p": int(att["id"]), "avv": int(dif["id"]), "carta": cb["ca"], "lato": "a"}
	var ctxd = {"g": gd, "p": int(dif["id"]), "avv": int(att["id"]), "carta": cb["cd"], "lato": "d"}
	var passo = int(f["passo"])
	f["passo"] = passo + 1
	var primo_dif = str(s["regole"]["priorita"]) == "difensore"
	match passo:
		0:
			cb["svelato"] = true
			cb["va"] = int(da.get("val", 0)) + int(s["giocatori"][ga].get("fatica", 0)) + _n_inv(s, ga, "att_piu1")
			cb["vd"] = int(dd.get("val", 0)) + (_n_inv(s, gd, "dif_piu1") if not dd.is_empty() else 0)
			_conta_carta(s, s["carte"][cb["ca"]])
			if not dd.is_empty():
				_conta_carta(s, s["carte"][cb["cd"]])
			_nota(s, "%s gioca %s (%d)%s." % [att["nome"], da["nome"], cb["va"],
				(" contro %s (%d)" % [dd["nome"], cb["vd"]]) if not dd.is_empty() else ", nessuna difesa"],
				{"k": "svela", "ca": s["carte"][cb["ca"]], "cd": s["carte"].get(cb["cd"], "")})
			# effetti immediati: prima chi ha la priorità
			if primo_dif:
				_spingi_fx(s, _ops(da, "subito"), ctxa, "a")
				_spingi_fx(s, _ops(dd, "subito"), ctxd, "d")
			else:
				_spingi_fx(s, _ops(dd, "subito"), ctxd, "d")
				_spingi_fx(s, _ops(da, "subito"), ctxa, "a")
		1:
			_spingi_fx(s, _ops(da, "durante"), ctxa, "a")
			_spingi_fx(s, _ops(dd, "durante"), ctxd, "d")
			_innesca(s, ga, "attacca", ctxa)
			_innesca(s, gd, "difende", ctxd)
		2:
			if not viva(att) or not viva(dif):
				cb["danno"] = 0
			else:
				var va = int(cb["va"]) + _stato(att, "furia") + _stato(att, "potenza")
				var vd = int(cb["vd"]) + _stato(dif, "guardia")
				att["stati"].erase("furia")
				var danno = max(0, va - vd) if (not dd.is_empty() or _stato(dif, "guardia") > 0) else va
				if danno > 0:
					danno += _stato(dif, "vulnerabile")
				if cb.has("tetto"):
					danno = min(danno, int(cb["tetto"]))
				# regola ufficiale: senza danni vince il difensore, anche se non ha giocato carte
				cb["vinto"] = "a" if danno > 0 else "d"
				if danno > 0 and dif["tipo"] == "eroe":
					for ab in def_comb(s, gd).get("abilita", []):
						if int(ab.get("riduci_danno", 0)) > 0:
							danno = max(0, danno - int(ab["riduci_danno"]))
							_nota(s, "%s: %s riduce il danno." % [dif["nome"], ab["nome"]])
				cb["danno"] = danno
				if danno > 0:
					s["_danno_comb"] = true
					_danno(s, int(dif["id"]), danno, ga)
					s["_danno_comb"] = false
				else:
					_nota(s, "%s para il colpo." % dif["nome"], {"k": "parata", "p": int(dif["id"])})
		3:
			var dopo_a = [] if bool(cb.get("no_dopo_a", false)) else _ops(da, "dopo")
			var dopo_d = [] if bool(cb.get("no_dopo_d", false)) else _ops(dd, "dopo")
			if primo_dif:
				_spingi_fx(s, dopo_a, ctxa, "a")
				_spingi_fx(s, dopo_d, ctxd, "d")
			else:
				_spingi_fx(s, dopo_d, ctxd, "d")
				_spingi_fx(s, dopo_a, ctxa, "a")
		4:
			_innesca(s, ga, "dopo_attacco", ctxa)
			var vinti = s["turno"].get("vinti", {})
			if cb["vinto"] in ["a", "d"]:
				var chi_v = str(ga if cb["vinto"] == "a" else gd)
				vinti[chi_v] = int(vinti.get(chi_v, 0)) + 1
				s["turno"]["vinti"] = vinti
			if cb["vinto"] == "a":
				_innesca(s, ga, "combattimento_vinto", ctxa)
			elif cb["vinto"] == "d":
				_innesca(s, gd, "combattimento_vinto", ctxd)
			_innesca(s, ga, "dopo_combattimento", ctxa)
			_innesca(s, gd, "dopo_combattimento", ctxd)
		_:
			if cb.get("mano_a", false):
				s["giocatori"][ga]["mano"].append(cb["ca"])
			elif cb.get("fondo_a", false):
				s["giocatori"][ga]["mazzo"].push_front(cb["ca"])
			else:
				_in_scarti(s, ga, cb["ca"], ctxa)
			if str(cb["cd"]) != "":
				if cb.get("mano_d", false):
					s["giocatori"][gd]["mano"].append(cb["cd"])
				elif cb.get("fondo_d", false):
					s["giocatori"][gd]["mazzo"].push_front(cb["cd"])
				else:
					_in_scarti(s, gd, cb["cd"], ctxd)
			s["comb"] = {}
			s["pila"].pop_back()
			for cp in s.get("compl", []):
				_spingi_fx(s, cp["ops"], cp["ctx"])
			s["compl"] = []


# Verso di Shakespeare: la carta giocata va nel verso invece che negli scarti. A 10 sillabe esatte scatta
# il completamento dell'ultima carta; con 10 o più il verso si scarta.
func _ha_verso(s: Dictionary, g: int) -> bool:
	for ab in def_comb(s, g).get("abilita", []):
		if bool(ab.get("verso", false)):
			return true
	return false


func verso_sillabe(s: Dictionary, g: int) -> int:
	var tot = 0
	for c in s["giocatori"][g].get("verso", []):
		tot += int(def_carta(s, c).get("sillabe", 0))
	return tot


## Mano iniziale e massima: alcuni eroi (Michelangelo) hanno un valore proprio.
func _lim_mano(s: Dictionary, g: int, chiave: String) -> int:
	for ab in def_comb(s, g).get("abilita", []):
		if ab.has("mano_max"):
			return int(ab["mano_max"])
	return int(s["regole"][chiave])


func _ha_calderone(s: Dictionary, g: int) -> bool:
	for ab in def_comb(s, g).get("abilita", []):
		if bool(ab.get("calderone", false)):
			return true
	return false


## I simboli diversi (r, v, g) delle carte nel calderone, come lista di lettere.
func _calderone_simboli(s: Dictionary, g: int) -> Array:
	var out = []
	for c in s["giocatori"][g].get("calderone", []):
		var i = str(def_carta(s, c).get("ingrediente", ""))
		if i != "" and not (i in out):
			out.append(i)
	return out


func _dispettoso(s: Dictionary, g: int) -> bool:
	for ab in def_comb(s, g).get("abilita", []):
		if bool(ab.get("dispettoso", false)):
			return true
	return false


func _loki_di(s: Dictionary, g: int) -> int:
	for j in s["giocatori"].size():
		if _dispettoso(s, j) and not s["giocatori"][j]["fuori"]:
			return j
	return -1


func _metti_invenzione(s: Dictionary, g: int, cid: String) -> void:
	var gg = s["giocatori"][g]
	if not gg.has("invenzioni"):
		gg["invenzioni"] = []
	gg["invenzioni"].append(cid)
	_nota(s, "%s infila %s sotto la scheda." % [gg["nome"], def_carta(s, cid)["nome"]])


func _n_inv(s: Dictionary, g: int, tipo: String) -> int:
	var n = 0
	for c in s["giocatori"][g].get("invenzioni", []):
		if str(def_carta(s, c).get("invenzione", "")) == tipo:
			n += 1
	return n


func _in_scarti(s: Dictionary, g: int, cid: String, ctx: Dictionary) -> void:
	if str(def_carta(s, cid).get("invenzione", "")) != "":
		_metti_invenzione(s, g, cid)
		return
	if bool(def_carta(s, cid).get("tranello", false)):
		var lk = _loki_di(s, g)
		if lk >= 0 and lk != g:
			s["giocatori"][lk]["scarti"].append(cid)
			_nota(s, "Il Tranello torna negli scarti di %s." % s["giocatori"][lk]["nome"])
			return
		if lk == g:
			var vit = -1
			for j in s["giocatori"].size():
				if nemici(s, g, j) and not s["giocatori"][j]["fuori"]:
					vit = j
					break
			if vit >= 0:
				s["giocatori"][vit]["mano"].append(cid)
				_nota(s, "Il Tranello finisce nella mano di %s." % s["giocatori"][vit]["nome"])
				return
	var gg = s["giocatori"][g]
	if _ha_calderone(s, g):
		if not gg.has("calderone"):
			gg["calderone"] = []
		gg["calderone"].append(cid)
		_nota(s, "%s mette una carta nel calderone." % gg["nome"])
		return
	if not _ha_verso(s, g):
		gg["scarti"].append(cid)
		return
	if not gg.has("verso"):
		gg["verso"] = []
	gg["verso"].append(cid)
	var tot = verso_sillabe(s, g)
	_nota(s, "%s: verso a %d sillabe." % [gg["nome"], tot])
	if tot >= 10:
		var d = def_carta(s, cid)
		var ops = []
		for e in d.get("fx", []):
			if str(e.get("quando", "")) == "completamento":
				ops.append(e)
		var torna = false
		if tot == 10:
			_nota(s, "%s completa il verso: %s." % [gg["nome"], d["nome"]])
			for e in ops:
				if str(e.get("op", "")) == "ritorna_mano":
					torna = true
			if not s.has("compl"):
				s["compl"] = []
			var ops2 = []
			for e in ops:
				if str(e.get("op", "")) != "ritorna_mano":
					var e2 = e.duplicate(true)
					if str(e2.get("per", "")) == "verso_altre":
						e2["n"] = int(e2.get("n", 1)) * maxi(0, gg["verso"].size() - 1)
						e2.erase("per")
					ops2.append(e2)
			if not ops2.is_empty():
				s["compl"].append({"ops": ops2, "ctx": ctx.duplicate()})
		for c in gg["verso"]:
			if torna and c == cid:
				gg["mano"].append(c)
			else:
				gg["scarti"].append(c)
		gg["verso"] = []


# Cestino di Cappuccetto Rosso: l'oggetto e' il simbolo della carta in cima agli scarti
# (all'inizio della partita il cestino e' la carta Cestino: simbolo jolly).
func _cestino_simbolo(s: Dictionary, g: int, escludi: String) -> String:
	var sc = s["giocatori"][g]["scarti"]
	var i = sc.size() - 1
	if i >= 0 and escludi != "" and str(sc[i]) == escludi:
		i -= 1
	if i < 0:
		return "jolly"
	return str(def_carta(s, str(sc[i])).get("simb", ""))


func _cestino_ha(s: Dictionary, g: int, simbolo: String, escludi: String) -> bool:
	var c = _cestino_simbolo(s, g, escludi)
	return c == simbolo or c == "jolly"


# Attacco d'opportunita' (Tomoe Gozen): quando un eroe avversario lascia la sua zona subisce 1 danno.
func _opportunita(s: Dictionary, p: Dictionary, prima: String) -> void:
	if p["tipo"] != "eroe" or prima == "" or str(p["nodo"]) == "":
		return
	for t in s["pedine"]:
		if t["tipo"] != "eroe" or not viva(t) or not nemici(s, int(t["g"]), int(p["g"])):
			continue
		for ab in def_comb(s, int(t["g"])).get("abilita", []):
			if ab.has("opportunita") and stessa_zona(s, prima, str(t["nodo"])) and not stessa_zona(s, str(p["nodo"]), str(t["nodo"])):
				_nota(s, "%s infligge 1 danno a %s (attacco d'opportunità)." % [t["nome"], p["nome"]])
				_danno(s, int(p["id"]), 1, int(t["g"]))


func _ops(d: Dictionary, quando: String) -> Array:
	var out = []
	for e in d.get("fx", []):
		if str(e.get("quando", "gioco")) == quando:
			out.append(e)
	return out


func _spingi_fx(s: Dictionary, ops: Array, ctx: Dictionary, lato: String = "") -> void:
	if ops.is_empty():
		return
	s["pila"].append({"t": "fx", "ops": ops, "i": 0, "ctx": ctx, "lato": lato})


func _innesca(s: Dictionary, g: int, quando: String, ctx: Dictionary) -> void:
	var e = _eroe(s, g)
	if not viva(e):
		return
	var abil = []
	for ab0 in def_comb(s, g).get("abilita", []):
		abil.append(ab0)
		for x in ab0.get("extra", []):
			var y = x.duplicate(true)
			y["nome"] = ab0["nome"]
			abil.append(y)
	for ab in abil:
		var qd = ab.get("quando", "")
		if (qd is Array and quando in qd) or str(qd) == quando:
			var c = {"g": g, "p": int(ctx.get("p", e["id"])), "avv": int(ctx.get("avv", -1)), "carta": "", "abil": ab["nome"], "lato": ctx.get("lato", "")}
			if _cond(s, ab.get("se", {}), c):
				_spingi_fx(s, ab.get("fai", []), c)


func _fx(s: Dictionary, f: Dictionary) -> void:
	var i = int(f["i"])
	if i >= f["ops"].size():
		s["pila"].pop_back()
		return
	f["i"] = i + 1
	var cb = s["comb"]
	# le carte annullate non fanno più nulla
	if f["lato"] == "a" and not cb.is_empty() and cb["annulla_a"]:
		return
	if f["lato"] == "d" and not cb.is_empty() and cb["annulla_d"]:
		return
	var op = f["ops"][i]
	var ctx = f["ctx"]
	if not _cond(s, op.get("se", {}), ctx):
		return
	_op(s, op, ctx)


func _cond(s: Dictionary, c: Dictionary, ctx: Dictionary) -> bool:
	if c.is_empty():
		return true
	var p = s["pedine"][int(ctx["p"])] if int(ctx.get("p", -1)) >= 0 else {}
	var a = s["pedine"][int(ctx["avv"])] if int(ctx.get("avv", -1)) >= 0 else {}
	var cb = s["comb"]
	for k in c:
		var v = c[k]
		var ok = true
		match k:
			"vinto":
				ok = not cb.is_empty() and ((cb["vinto"] == ctx.get("lato", "")) == bool(v))
			"io_tipo":
				ok = not p.is_empty() and p["tipo"] == str(v)
			"avv_tipo":
				ok = not a.is_empty() and a["tipo"] == str(v)
			"adiacente":
				ok = not p.is_empty() and not a.is_empty() and viva(p) and viva(a) and (adiacenti(s, p["nodo"], a["nodo"]) == bool(v))
			"pv_max":
				ok = not p.is_empty() and int(p["pv"]) <= int(v)
			"pv_min":
				ok = not p.is_empty() and int(p["pv"]) >= int(v)
			"avv_pv_max":
				ok = not a.is_empty() and int(a["pv"]) <= int(v)
			"gregario_adiacente_avv":
				ok = false
				if not a.is_empty() and not p.is_empty():
					for q in s["pedine"]:
						if int(q["g"]) == int(p["g"]) and q["tipo"] != "eroe" and viva(q) and adiacenti(s, q["nodo"], a["nodo"]):
							ok = true
			"calderone":
				var simb = _calderone_simboli(s, int(ctx["g"]))
				ok = true
				for ch in str(v):
					if not (ch in simb):
						ok = false
			"cestino":
				ok = _cestino_ha(s, int(ctx["g"]), str(v), str(ctx.get("carta", "")))
			"mano_max":
				ok = s["giocatori"][int(ctx["g"])]["mano"].size() <= int(v)
			"mano_min":
				ok = s["giocatori"][int(ctx["g"])]["mano"].size() >= int(v)
			"danno_min":
				ok = not cb.is_empty() and int(cb["danno"]) >= int(v)
			"senza_difesa":
				ok = not cb.is_empty() and ((str(cb["cd"]) == "") == bool(v))
			"gregari_min":
				ok = _gregari_vivi(s, int(ctx["g"])) >= int(v)
			"gregari_max":
				ok = _gregari_vivi(s, int(ctx["g"])) <= int(v)
			"attaccante":
				ok = (ctx.get("lato", "") == "a") == bool(v)
			"gregari_adiacenti_avv_min":
				ok = not a.is_empty() and _gregari_adiacenti(s, int(ctx["g"]), a["nodo"]) >= int(v)
			"combattente":
				ok = str(s["giocatori"][int(ctx["g"])]["comb"]) == str(v)
			"non_combattente":
				ok = str(s["giocatori"][int(ctx["g"])]["comb"]) != str(v)
			"avv_giocato":
				var ca_av = ""
				if not s["comb"].is_empty():
					ca_av = str(s["comb"]["cd"]) if ctx.get("lato", "") == "a" else str(s["comb"]["ca"])
				ok = ca_av != "" and ca_av != "?" and str(def_carta(s, ca_av).get("nome", "")).begins_with(str(v))
			"avv_giocato_non":
				var ca_av2 = ""
				if not s["comb"].is_empty():
					ca_av2 = str(s["comb"]["cd"]) if ctx.get("lato", "") == "a" else str(s["comb"]["ca"])
				ok = not (ca_av2 != "" and ca_av2 != "?" and str(def_carta(s, ca_av2).get("nome", "")).begins_with(str(v)))
			"mano_avv_maggiore":
				var avm = _g_avv(s, ctx)
				ok = avm >= 0 and (s["giocatori"][avm]["mano"].size() > s["giocatori"][int(ctx["g"])]["mano"].size()) == bool(v)
			"alleati_adiacenti_avv_min":
				ok = not a.is_empty() and _alleati_adiacenti(s, int(ctx["g"]), a["nodo"], int(ctx.get("p", -1))) >= int(v)
			"gregari_zona_avv_min":
				ok = not a.is_empty() and _gregari_in_zona(s, int(ctx["g"]), a["nodo"]) >= int(v)
			"gregari_zona_min":
				ok = not p.is_empty() and viva(p) and _gregari_in_zona(s, int(ctx["g"]), p["nodo"]) >= int(v)
			"nemico_accerchiato_min":
				ok = not _accerchiati(s, int(ctx["g"]), int(v)).is_empty()
			"attacchi_turno_min":
				ok = not p.is_empty() and int(s["turno"].get("att_pid", {}).get(str(p["id"]), 0)) >= int(v)
			"mosso_turno":
				ok = not p.is_empty() and (_partenza(s, p) != str(p["nodo"])) == bool(v)
			"uno_mosso_turno":
				ok = (not p.is_empty() and _partenza(s, p) != str(p["nodo"])) or (not a.is_empty() and _partenza(s, a) != str(a["nodo"]))
			"fuori_zona_partenza":
				ok = not p.is_empty() and viva(p) and _partenza(s, p) != "" and not stessa_zona(s, _partenza(s, p), p["nodo"])
			"vinto_turno":
				ok = (int(s["turno"].get("vinti", {}).get(str(ctx["g"]), 0)) > 0) == bool(v)
			"senza_manovra":
				ok = (int(s["turno"].get("manovre", 0)) == 0) == bool(v)
			"val_avv_min":
				var cav = ""
				if not cb.is_empty():
					cav = str(cb["cd"]) if ctx.get("lato", "") == "a" else str(cb["ca"])
				ok = cav != "" and int(def_carta(s, cav).get("val", 0)) >= int(v)
			"val_avv_is":
				var cav2 = ""
				if not cb.is_empty():
					cav2 = str(cb["cd"]) if ctx.get("lato", "") == "a" else str(cb["ca"])
				ok = cav2 != "" and int(def_carta(s, cav2).get("val", 0)) == int(v)
			"avv_accerchiato":
				var nac = 0
				if not p.is_empty() and not a.is_empty() and viva(a):
					for q in s["pedine"]:
						if int(q["g"]) == int(p["g"]) and viva(q) and not q.get("riserva", false) and adiacenti(s, str(q["nodo"]), str(a["nodo"])):
							nac += 1
				ok = (nac >= 2) == bool(v)
			"avv_pv_min":
				ok = not a.is_empty() and int(a["pv"]) >= int(v)
			"su_segnalino":
				var chi_s = str(v.get("chi", "io"))
				var su_io = not p.is_empty() and viva(p) and segn_ha(s, str(v["tipo"]), str(p["nodo"]))
				var su_av = not a.is_empty() and viva(a) and segn_ha(s, str(v["tipo"]), str(a["nodo"]))
				ok = su_io if chi_s == "io" else (su_av if chi_s == "avv" else (su_io or su_av))
				if bool(v.get("assente", false)):
					ok = not ok
			"alleato_adiacente":
				ok = false
				if not p.is_empty() and viva(p):
					for q in s["pedine"]:
						if int(q["g"]) == int(p["g"]) and q["id"] != p["id"] and viva(q) and not q.get("riserva", false) and adiacenti(s, str(p["nodo"]), str(q["nodo"])):
							ok = true
			"segn_rango":
				var nsg = _segn_conta(s, str(v["tipo"]))
				ok = nsg >= int(v.get("min", 0)) and nsg <= int(v.get("max", 99))
			"ris_min":
				ok = _ris(s, int(ctx["g"]), str(v["risorsa"])) >= int(v["n"])
			"avv_vivo":
				ok = not a.is_empty() and viva(a) == bool(v)
			"postura":
				ok = str(s["giocatori"][int(ctx["g"])].get("postura", "")) == str(v)
			"nemico_adiacente":
				ok = (not _bersagli(s, "nemici_adiacenti", ctx).is_empty()) == bool(v)
			"nemico_zona":
				ok = (not _bersagli(s, "nemici_zona", ctx).is_empty()) == bool(v)
			"pv_meno_avv":
				ok = not p.is_empty() and not a.is_empty() and (int(p["pv"]) < int(a["pv"])) == bool(v)
			"combattimento_perso":
				ok = not cb.is_empty() and ((cb.get("vinto", "") != "" and cb["vinto"] != ctx.get("lato", "")) == bool(v))
			"eroe_stessa_zona":
				var er = _eroe(s, int(ctx["g"]))
				ok = (not p.is_empty() and p["tipo"] != "eroe" and viva(er) and stessa_zona(s, str(er["nodo"]), str(p["nodo"]))) == bool(v)
			"riserva_min":
				var nr = 0
				for q in s["pedine"]:
					if int(q["g"]) == int(ctx["g"]) and q.get("riserva", false):
						nr += 1
				ok = nr >= int(v)
			"alleato_vicino":
				ok = not a.is_empty() and (_alleati_adiacenti(s, int(ctx["g"]), a["nodo"], int(ctx.get("p", -1))) > 0) == bool(v)
		if not ok:
			return false
	return true


func _quanto(s: Dictionary, op: Dictionary, ctx: Dictionary) -> int:
	var n = int(op.get("n", 1))
	match str(op.get("per", "")):
		"gregari_vivi":
			n *= _gregari_vivi(s, int(ctx["g"]))
		"pv_persi":
			var e = _eroe(s, int(ctx["g"]))
			n *= int((int(e["pvmax"]) - int(e["pv"])) / max(1, int(op.get("ogni", 4))))
		"carte_mano":
			n *= s["giocatori"][int(ctx["g"])]["mano"].size() / max(1, int(op.get("ogni", 2)))
		"segnalini":
			n *= _segn_conta(s, str(op.get("tipo", "")))
		"segn_adiacenti_avv":
			var cnt = 0
			if int(ctx.get("avv", -1)) >= 0:
				for v in vicini(s, str(s["pedine"][int(ctx["avv"])]["nodo"])):
					if segn_ha(s, str(op.get("tipo", "")), v):
						cnt += 1
			n *= cnt
		"risorsa":
			n *= _ris(s, int(ctx["g"]), str(op.get("risorsa", "")))
		"val_avv":
			var cvv = ""
			if not s["comb"].is_empty():
				cvv = str(s["comb"]["cd"]) if ctx.get("lato", "") == "a" else str(s["comb"]["ca"])
			n *= int(def_carta(s, cvv).get("val", 0)) if cvv != "" and cvv != "?" else 0
		"carte_mano_avv":
			var avc = _g_avv(s, ctx)
			n *= s["giocatori"][avc]["mano"].size() if avc >= 0 else 0
		"tranelli_mano_avv":
			var ntr = 0
			for j in s["giocatori"].size():
				if j != int(ctx["g"]):
					for c in s["giocatori"][j]["mano"]:
						if bool(def_carta(s, c).get("tranello", false)):
							ntr += 1
			n *= ntr
		"sciagure_rivelate":
			n *= s["giocatori"][int(ctx["g"])]["vaso"]["riv"].size() if s["giocatori"][int(ctx["g"])].has("vaso") else 0
		"dobloni_pagati":
			n *= int(s["comb"].get("dobl", 0)) if not s["comb"].is_empty() else 0
		"calderone_simboli":
			n *= _calderone_simboli(s, int(ctx["g"])).size()
		"gruppo_verso":
			var qv = 0
			for c in s["giocatori"][int(ctx["g"])].get("verso", []):
				if str(def_carta(s, c).get("gruppo", "")) == str(op.get("gruppo", "")):
					qv += 1
			n *= qv
		"verso_altre":
			n *= maxi(0, s["giocatori"][int(ctx["g"])].get("verso", []).size() - (1 if bool(op.get("incl", false)) else 0))
		"gruppo_scarti":
			var qt = 0
			for c in s["giocatori"][int(ctx["g"])]["scarti"]:
				if str(def_carta(s, c).get("gruppo", "")) == str(op.get("gruppo", "")):
					qt += 1
			n *= qt
		"gregari_adiacenti":
			if int(ctx.get("avv", -1)) >= 0:
				n *= _gregari_adiacenti(s, int(ctx["g"]), s["pedine"][int(ctx["avv"])]["nodo"])
			else:
				n = 0
		"alleati_adiacenti":
			if int(ctx.get("avv", -1)) >= 0:
				n *= _alleati_adiacenti(s, int(ctx["g"]), s["pedine"][int(ctx["avv"])]["nodo"], int(ctx.get("p", -1)))
			else:
				n = 0
		"danno":
			n *= int(s["comb"].get("danno", 0)) if not s["comb"].is_empty() else 0
	if op.has("max"):
		n = min(n, int(op["max"]))
	return n


func _op(s: Dictionary, op: Dictionary, ctx: Dictionary) -> void:
	var g = int(ctx["g"])
	var n = _quanto(s, op, ctx)
	var chi = g
	if str(op.get("chi", "io")) == "avv":
		chi = _g_avv(s, ctx)
	match str(op.get("op", "")):
		"pesca":
			if chi >= 0:
				if op.has("fino_a"):
					n = maxi(0, int(op["fino_a"]) - s["giocatori"][chi]["mano"].size())
				_pesca(s, chi, n, true)
		"scarta":
			if chi < 0:
				return
			if str(op.get("modo", "caso")) == "scelta":
				s["pila"].append({"t": "scarta", "g": chi, "n": n})
			else:
				for _k in n:
					var mano = s["giocatori"][chi]["mano"]
					if mano.is_empty():
						break
					var c = mano[_caso(s, mano.size())]
					_nota(s, "%s scarta %s." % [s["giocatori"][chi]["nome"], def_carta(s, c)["nome"]])
					_scarta(s, chi, c)
		"valore":
			var cb = s["comb"]
			if cb.is_empty():
				return
			var k = "va" if ctx.get("lato", "") == "a" else "vd"
			if ctx.get("lato", "") == "" and int(ctx.get("p", -1)) >= 0:
				k = "va" if int(cb["att"]) == int(ctx["p"]) else "vd"
			if str(op.get("a", "io")) == "avv":
				k = "vd" if k == "va" else "va"
			cb[k] = max(0, int(cb[k]) + n)
		"imposta", "azzera_avv":
			var cb = s["comb"]
			if cb.is_empty():
				return
			var mia = "va" if ctx.get("lato", "") == "a" else "vd"
			if ctx.get("lato", "") == "" and int(ctx.get("p", -1)) >= 0:
				mia = "va" if int(cb["att"]) == int(ctx["p"]) else "vd"
			if str(op["op"]) == "imposta":
				cb[mia] = max(0, n)
			else:
				cb["vd" if mia == "va" else "va"] = 0
				_nota(s, "Il valore della carta avversaria viene ignorato.")
		"evoca":
			var pe = s["pedine"][int(ctx["p"])] if int(ctx.get("p", -1)) >= 0 else {}
			var usati = []
			for _k in n:
				var rid = _riserva(s, chi, usati)
				if rid < 0:
					break
				var cand = _nodi_evoca(s, str(op.get("dove", "adiacente")), pe)
				if cand.is_empty():
					break
				usati.append(rid)
				s["pila"].append({"t": "schiera", "p": rid, "nodi": cand})
		"scambia":
			var pe2 = s["pedine"][int(ctx["p"])] if int(ctx.get("p", -1)) >= 0 else {}
			if pe2.is_empty() or not viva(pe2):
				return
			var cand2 = _nodi_evoca(s, "zona", pe2)
			if cand2.is_empty():
				return
			s["pila"].append({"t": "schiera", "p": int(pe2["id"]), "nodi": cand2, "lascia": _riserva(s, chi, [])})
		"annulla":
			var cb = s["comb"]
			if cb.is_empty():
				return
			var gb = int(s["pedine"][int(cb["dif"] if ctx.get("lato", "") == "a" else cb["att"])]["g"])
			for ab in def_comb(s, gb).get("abilita", []):
				if bool(ab.get("immune_annulla", false)):
					_nota(s, "%s: gli effetti delle carte non possono essere annullati." % ab["nome"])
					return
			var carta_bers = str(cb["cd"]) if ctx.get("lato", "") == "a" else str(cb["ca"])
			if carta_bers != "" and carta_bers != "?" and bool(def_carta(s, carta_bers).get("inannullabile", false)):
				_nota(s, "Gli effetti di %s non possono essere annullati." % def_carta(s, carta_bers)["nome"])
				return
			if ctx.get("lato", "") == "a":
				cb["annulla_d"] = true
			else:
				cb["annulla_a"] = true
			_nota(s, "Gli effetti della carta avversaria sono annullati.")
		"loki_riprende_scarto":
			var lkr = _g_avv(s, ctx)
			if lkr >= 0 and not s["giocatori"][lkr]["scarti"].is_empty():
				var cr2 = s["giocatori"][lkr]["scarti"].pop_back()
				s["giocatori"][lkr]["mano"].append(cr2)
				_nota(s, "%s rimette in mano %s." % [s["giocatori"][lkr]["nome"], def_carta(s, cr2)["nome"]])
		"annulla_dopo":
			var cbn = s["comb"]
			if not cbn.is_empty():
				cbn["no_dopo_d" if ctx.get("lato", "") == "a" else "no_dopo_a"] = true
				_nota(s, "Gli effetti DOPO IL COMBATTIMENTO della carta avversaria sono annullati.")
		"rimuovi_scarti":
			var gr = s["giocatori"][g]
			var tipi = op.get("tipi", [])
			var tolti = 0
			for c in gr["scarti"].duplicate():
				if tolti >= int(op.get("max", 4)):
					break
				if str(def_carta(s, c).get("tipo", "")) in tipi:
					gr["scarti"].erase(c)
					if not gr.has("rimosse"):
						gr["rimosse"] = []
					gr["rimosse"].append(c)
					tolti += 1
			if tolti > 0:
				_nota(s, "%s rimuove dal gioco %d carte." % [gr["nome"], tolti])
			match str(op.get("dà", "")):
				"azioni":
					s["turno"]["azioni"] = int(s["turno"]["azioni"]) + tolti
				"cura":
					_op(s, {"op": "cura", "n": tolti, "a": "io"}, ctx)
				"valore":
					_op(s, {"op": "valore", "n": tolti}, ctx)
		"scarti_in_fondo":
			var gsf = s["giocatori"][g]
			if not gsf["scarti"].is_empty():
				var nuovo = gsf["scarti"].duplicate()
				nuovo.append_array(gsf["mazzo"])
				gsf["mazzo"] = nuovo
				gsf["scarti"] = []
				_nota(s, "%s mette gli scarti in fondo al mazzo." % gsf["nome"])
		"scambia_valori":
			var cbs = s["comb"]
			if not cbs.is_empty():
				var tmp = cbs["va"]
				cbs["va"] = cbs["vd"]
				cbs["vd"] = tmp
				_nota(s, "I valori delle due carte sono scambiati.")
		"avv_guarda_mia":
			# l'avversario (Loki) guarda la mano di chi ha giocato e sceglie la carta da scartare
			var lkv = _g_avv(s, ctx)
			if lkv >= 0 and not s["giocatori"][g]["mano"].is_empty():
				s["pila"].append({"t": "guarda", "g": lkv, "da": g, "scarta": true})
		"sindri":
			var avs = _g_avv(s, ctx)
			if avs >= 0:
				var oz = []
				if not s["giocatori"][avs]["mano"].is_empty():
					oz.append({"nome": "Scarto 1 carta", "fai": [{"op": "scarta", "n": 1, "chi": "avv", "modo": "scelta"}]})
				oz.append({"nome": "Il valore della mia carta cala di 3", "fai": [{"op": "valore", "n": -3, "a": "avv"}]})
				s["pila"].append({"t": "scegli_fx", "g": avs, "chiave": "sindri%d" % int(s["seq"]), "msg": "Scarti 1 carta? Altrimenti il valore della tua carta cala di 3.", "opzioni": oz, "ctx": ctx})
		"rivela_mano_valore":
			var avr2 = _g_avv(s, ctx)
			if avr2 >= 0 and not s["giocatori"][avr2]["mano"].is_empty():
				var mano2 = s["giocatori"][avr2]["mano"]
				var scelta = ""
				var mx = -1
				for c in mano2:
					var dcr = def_carta(s, c)
					var pt = int(dcr.get("slancio", 0)) + (100 if bool(dcr.get("tranello", false)) else 0)
					if pt > mx:
						mx = pt
						scelta = c
				var dsc = def_carta(s, scelta)
				_nota(s, "%s rivela %s." % [s["giocatori"][avr2]["nome"], dsc["nome"]])
				if bool(dsc.get("tranello", false)):
					mano2.erase(scelta)
					s["giocatori"][g]["mano"].append(scelta)
					_nota(s, "Il Tranello passa nella mano di %s." % s["giocatori"][g]["nome"])
				else:
					_op(s, {"op": "valore", "n": int(dsc.get("slancio", 0))}, ctx)
		"scarta_mazzo_valore":
			var gm = s["giocatori"][g]
			if gm["mazzo"].is_empty():
				return
			var cm = gm["mazzo"].pop_back() if str(op.get("da", "cima")) == "cima" else gm["mazzo"].pop_front()
			var vm = int(def_carta(s, cm).get("slancio", 0))
			_nota(s, "%s scarta %s dal mazzo: +%d." % [gm["nome"], def_carta(s, cm)["nome"], vm])
			gm["scarti"].append(cm)
			_op(s, {"op": "valore", "n": vm}, ctx)
		"apri_vaso":
			if s["giocatori"][g].has("vaso") and not s["giocatori"][g]["vaso"]["mazzo"].is_empty():
				s["pila"].append({"t": "vaso", "g": g, "fase": 0, "ctx": ctx})
		"vaso_speranza":
			if s["giocatori"][g].has("vaso"):
				s["giocatori"][g]["vaso"]["speranza"] = true
		"fatica":
			s["giocatori"][g]["fatica"] = int(s["giocatori"][g].get("fatica", 0)) + n
		"riscatto":
			var avr = _g_avv(s, ctx)
			s["pila"].append({"t": "riscatto", "g": avr, "bb": g, "n": n, "fai": op.get("fai", []), "ctx": ctx, "lato": str(ctx.get("lato", ""))})
		"ruba_dobloni":
			var rb = mini(n, _tesoro(s, g))
			if rb > 0:
				_ris_aggiungi(s, g, "dobloni", rb)
				_nota(s, "%s ruba %d dobloni dallo Scrigno." % [s["giocatori"][g]["nome"], rb])
		"calderone_scarta":
			var gcz = s["giocatori"][g]
			for c in gcz.get("calderone", []):
				gcz["scarti"].append(c)
			gcz["calderone"] = []
			_nota(s, "%s svuota il calderone." % gcz["nome"])
		"calderone_riprendi":
			var gcr = s["giocatori"][g]
			if not gcr.get("calderone", []).is_empty():
				var cr = gcr["calderone"].pop_back()
				gcr["mano"].append(cr)
		"azione":
			if g == int(s["turno"]["g"]):
				var uv = "uv_" + str(op.get("una_volta", ""))
				if str(op.get("una_volta", "")) != "" and s["turno"].get(uv, false):
					return
				if str(op.get("una_volta", "")) != "":
					s["turno"][uv] = true
				s["turno"]["azioni"] = int(s["turno"]["azioni"]) + n
		"tetto":
			if not s["comb"].is_empty() and ctx.get("lato", "") == "d":
				s["comb"]["tetto"] = n
		"no_pesca":
			if chi >= 0:
				var np = s["turno"].get("no_pesca", [])
				np.append(chi)
				s["turno"]["no_pesca"] = np
				_nota(s, "%s non può pescare carte per questo turno." % s["giocatori"][chi]["nome"])
		"fermi":
			s["turno"]["fermi"] = true
			_nota(s, "Per il resto del turno nessun combattente può lasciare il suo spazio.")
		"vinci":
			if not s["comb"].is_empty():
				s["comb"]["vinto"] = str(ctx.get("lato", "a"))
		"facoltativo":
			s["pila"].append({"t": "facolt", "ops": op.get("fai", []), "ctx": ctx, "msg": str(op.get("msg", "Vuoi applicare l'effetto?"))})
		"potenzia_attacco":
			if not s["comb"].is_empty() and ctx.get("lato", "") == "a":
				s["pila"].append({"t": "potenzia_att", "g": g, "pesca_se_no": bool(op.get("pesca_se_no", false)), "lato": "a", "solo_cieco": bool(op.get("solo_cieco", false))})
		"potenzia_difesa":
			if not s["comb"].is_empty() and ctx.get("lato", "") == "d":
				s["pila"].append({"t": "potenzia_att", "g": g, "lato": "d", "solo_cieco": bool(op.get("solo_cieco", false))})
		"recupera":
			var gg2 = s["giocatori"][g]
			if str(op.get("modo", "scelta")) == "tutte":
				var presi = []
				for c in gg2["scarti"]:
					if str(def_carta(s, c).get("gruppo", "")) == str(op.get("gruppo", "")):
						presi.append(c)
				for c in presi:
					gg2["scarti"].erase(c)
					gg2["mano"].append(c)
				if not presi.is_empty():
					_nota(s, "%s riprende %d carte dagli scarti." % [gg2["nome"], presi.size()])
			elif str(op.get("modo", "scelta")) == "caso":
				if gg2["scarti"].is_empty():
					return
				var c = gg2["scarti"][_caso(s, gg2["scarti"].size())]
				gg2["scarti"].erase(c)
				gg2["mano"].append(c)
				_nota(s, "%s riprende una carta a caso dagli scarti." % gg2["nome"])
			else:
				s["pila"].append({"t": "scegli_scarto", "g": g, "dove": str(op.get("dove", "mano")), "filtro": str(op.get("filtro", ""))})
		"segnalino_metti":
			var tp = str(op.get("tipo", ""))
			var rs = str(op.get("riserva", ""))
			if rs != "" and _ris(s, g, rs) < 1:
				return
			var nodi_s = _nodi_segn(s, str(op.get("dove", "io")), ctx)
			if str(op.get("dove", "io")).begins_with("scelta_"):
				var lib = []
				for nn in nodi_s:
					if not segn_ha(s, tp, nn) and not (nn in lib):
						lib.append(nn)
				if lib.size() == 1:
					_segn_metti(s, tp, lib[0])
					if rs != "":
						_ris_aggiungi(s, g, rs, -1)
				elif lib.size() > 1:
					s["pila"].append({"t": "scegli_nodo", "g": g, "tipo": tp, "nodi": lib, "riserva": rs})
			else:
				var messo = false
				for nn in nodi_s:
					if rs != "" and _ris(s, g, rs) < 1:
						break
					if not segn_ha(s, tp, nn):
						_segn_metti(s, tp, nn)
						messo = true
						if rs != "" and str(op.get("dove", "io")) == "alleati_mossi":
							_ris_aggiungi(s, g, rs, -1)
				if messo and rs != "" and str(op.get("dove", "io")) != "alleati_mossi":
					_ris_aggiungi(s, g, rs, -1)
		"segnalino_togli_tutti":
			s["segn"].erase(str(op.get("tipo", "")))
			_nota(s, "Tolti tutti i segnalini %s." % str(op.get("tipo", "")))
		"ris_guadagna":
			_ris_aggiungi(s, g, str(op.get("risorsa", "")), int(op.get("n", 1)), int(op.get("max", 99)))
		"ris_imposta":
			s["giocatori"][g]["ris"][str(op.get("risorsa", ""))] = int(op.get("n", 0))
		"ris_guadagna_boost":
			# guadagna risorse pari al valore BOOST di una carta avversaria scartata a caso
			var avb = _g_avv(s, ctx)
			if avb >= 0 and not s["giocatori"][avb]["mano"].is_empty():
				var mb = s["giocatori"][avb]["mano"]
				var cb2 = mb[_caso(s, mb.size())]
				mb.erase(cb2)
				_scarta(s, avb, cb2)
				_ris_aggiungi(s, g, str(op.get("risorsa", "")), int(def_carta(s, cb2).get("slancio", 0)), int(op.get("max", 99)))
		"spendi_quanti":
			if _ris(s, g, str(op.get("risorsa", ""))) > 0:
				s["pila"].append({"t": "spendi_quanti", "g": g, "risorsa": str(op.get("risorsa", "")), "fai": op.get("fai", []), "ctx": ctx})
		"scegli_fx":
			s["pila"].append({"t": "scegli_fx", "g": g, "chiave": str(op.get("chiave", "")), "opzioni": op.get("opzioni", []), "ctx": ctx,
				"opzionale": bool(op.get("opzionale", false)), "msg": str(op.get("msg", "Scegli un effetto."))})
		"lancia":
			s["pila"].append({"t": "lancia", "g": g, "ctx": ctx})
		"da_boost":
			var av2 = _g_avv(s, ctx)
			var mio = s["giocatori"][g]
			var cc = ""
			var fonte = str(op.get("fonte", ""))
			match fonte:
				"mazzo_mio_scarta", "mazzo_mio_rivela":
					if not mio["mazzo"].is_empty():
						cc = mio["mazzo"].back()
				"mazzo_avv_scarta", "mazzo_avv_rivela", "confronto":
					if av2 >= 0 and not s["giocatori"][av2]["mazzo"].is_empty():
						cc = s["giocatori"][av2]["mazzo"].back()
				"mano_avv_caso":
					if av2 >= 0 and not s["giocatori"][av2]["mano"].is_empty():
						cc = s["giocatori"][av2]["mano"][_caso(s, s["giocatori"][av2]["mano"].size())]
				"carta_avv":
					if not s["comb"].is_empty():
						cc = str(s["comb"].get("cd", "")) if ctx.get("lato", "") == "a" else str(s["comb"].get("ca", ""))
			var bo = 0
			if cc != "" and cc != "?":
				bo = int(def_carta(s, cc).get("slancio", 0))
			if fonte == "mazzo_mio_scarta" and cc != "":
				mio["mazzo"].erase(cc)
				_scarta(s, g, cc)
				_nota(s, "%s scarta la prima carta del mazzo: %s." % [mio["nome"], def_carta(s, cc)["nome"]])
			elif fonte == "mazzo_avv_scarta" and cc != "":
				s["giocatori"][av2]["mazzo"].erase(cc)
				_scarta(s, av2, cc)
				_nota(s, "%s scarta la prima carta del mazzo: %s." % [s["giocatori"][av2]["nome"], def_carta(s, cc)["nome"]])
			elif fonte == "mano_avv_caso" and cc != "":
				s["giocatori"][av2]["mano"].erase(cc)
				_scarta(s, av2, cc)
				_nota(s, "%s scarta a caso %s." % [s["giocatori"][av2]["nome"], def_carta(s, cc)["nome"]])
			elif fonte == "mazzo_mio_rivela" and cc != "":
				_nota(s, "%s rivela %s dal mazzo." % [mio["nome"], def_carta(s, cc)["nome"]])
			var tot = bo * int(op.get("mult", 1))
			match str(op.get("effetto", "")):
				"valore":
					_op(s, {"op": "valore", "n": tot}, ctx)
				"cura":
					_op(s, {"op": "cura", "n": tot, "a": "io"}, ctx)
				"pesca":
					_op(s, {"op": "pesca", "n": tot}, ctx)
				"danno":
					var bo2 = 0
					var mia = mio["mazzo"].back() if not mio["mazzo"].is_empty() else ""
					if mia != "":
						bo2 = int(def_carta(s, mia).get("slancio", 0))
					_nota(s, "Confronto dei BOOST: %d contro %d." % [bo2, bo])
					if bo2 > bo:
						_op(s, {"op": "danno", "n": int(op.get("n", 1)), "a": "avv"}, ctx)
				"fondo":
					if cc != "":
						s["pila"].append({"t": "facolt", "ops": [{"op": "cima_in_fondo"}], "ctx": ctx, "msg": "Prima carta del mazzo avversario: %s. La metti in fondo?" % def_carta(s, cc)["nome"]})
		"riprendi_carta":
			# "questa": la carta giocata torna in mano a fine combattimento; "cima_scarti": si riprende la prima degli scarti
			if str(op.get("che", "questa")) == "questa":
				if not s["comb"].is_empty():
					s["comb"]["mano_a" if ctx.get("lato", "") == "a" else "mano_d"] = true
					_nota(s, "%s riprende in mano la carta giocata." % s["giocatori"][g]["nome"])
			else:
				var sc2 = s["giocatori"][g]["scarti"]
				if not sc2.is_empty():
					var c2 = sc2.pop_back()
					s["giocatori"][g]["mano"].append(c2)
					_nota(s, "%s riprende %s dagli scarti." % [s["giocatori"][g]["nome"], def_carta(s, str(c2))["nome"]])
		"carta_in_fondo":
			if not s["comb"].is_empty():
				var kf = "fondo_a" if ctx.get("lato", "") == "a" else "fondo_d"
				if kf == "fondo_a" or str(s["comb"].get("cd", "")) != "":
					s["comb"][kf] = true
					_nota(s, "La carta giocata andrà in fondo al mazzo.")
		"mano_nel_mazzo":
			var gm = s["giocatori"][g]
			for c in gm["mano"]:
				gm["mazzo"].append(c)
			gm["mano"] = []
			_mescola(s, gm["mazzo"])
			_nota(s, "%s rimescola la mano nel mazzo." % gm["nome"])
		"cima_in_fondo":
			var av3 = _g_avv(s, ctx)
			if av3 >= 0 and not s["giocatori"][av3]["mazzo"].is_empty():
				s["giocatori"][av3]["mazzo"].push_front(s["giocatori"][av3]["mazzo"].pop_back())
				_nota(s, "La carta va in fondo al mazzo di %s." % s["giocatori"][av3]["nome"])
		"forza_difesa":
			# Loki, In cerca di guai: la difesa giocata torna in mano e Loki ne sceglie un'altra
			var cbf = s.get("comb", {})
			if cbf.is_empty() or str(cbf.get("cd", "")) == "":
				return
			var avf = _g_avv(s, ctx)
			if avf < 0:
				return
			s["giocatori"][avf]["mano"].append(cbf["cd"])
			_nota(s, "La difesa di %s torna nella sua mano." % s["giocatori"][avf]["nome"])
			cbf["cd"] = ""
			cbf["vd"] = 0
			s["pila"].append({"t": "forza", "g": g, "da": avf})
		"cima_mazzo":
			# Il futuro del ninjutsu: guarda la prima carta di un mazzo qualsiasi, puoi metterla in fondo
			s["pila"].append({"t": "cima", "g": g, "fase": 0})
		"guarda_mano":
			var av = _g_avv(s, ctx)
			if av >= 0 and not s["giocatori"][av]["mano"].is_empty():
				s["pila"].append({"t": "guarda", "g": g, "da": av, "scarta": bool(op.get("scarta", false))})
		"scambia_avv":
			if _fermi(s) or int(ctx.get("avv", -1)) < 0 or int(ctx.get("p", -1)) < 0:
				return
			var p1 = s["pedine"][int(ctx["p"])]
			var p2 = s["pedine"][int(ctx["avv"])]
			if not viva(p1) or not viva(p2):
				return
			var tmp = str(p1["nodo"])
			p1["nodo"] = p2["nodo"]
			p2["nodo"] = tmp
			_nota(s, "%s e %s si scambiano di posto." % [p1["nome"], p2["nome"]], {"k": "mov", "p": int(p1["id"]), "n": p1["nodo"]})
		"guarda_mazzo":
			_nota(s, "%s guarda le prime carte del mazzo avversario." % s["giocatori"][g]["nome"])
		"postura":
			var gp = s["giocatori"][g]
			var fra = op.get("fra", [])
			if str(op.get("a", "")) == "ciclo" and fra.size() > 1:
				var ip = fra.find(str(gp.get("postura", "")))
				gp["postura"] = str(fra[(ip + 1) % fra.size()])
			else:
				gp["postura"] = str(op.get("nome", ""))
			_nota(s, "%s cambia postura: %s." % [gp["nome"], gp["postura"]])
		"rimescola":
			var gg = s["giocatori"][g]
			gg["mazzo"].append_array(gg["scarti"])
			gg["scarti"] = []
			_mescola(s, gg["mazzo"])
			_nota(s, "%s rimescola gli scarti nel mazzo." % gg["nome"])
		"danno", "cura", "stato", "muovi", "piazza":
			var sel = str(op.get("a", "avv" if op["op"] in ["danno"] else "io"))
			if sel.begins_with("scelta"):
				var cand = _candidati(s, sel, ctx)
				if cand.is_empty():
					return
				if cand.size() == 1:
					var o2 = op.duplicate(true)
					o2["a"] = "pid:%d" % int(cand[0])
					_op(s, o2, ctx)
				else:
					s["pila"].append({"t": "bersaglio", "op": op, "ctx": ctx, "cand": cand})
				return
			for pid in _bersagli(s, sel, ctx):
				var p = s["pedine"][pid]
				if not viva(p):
					continue
				match str(op["op"]):
					"danno":
						_danno(s, pid, n, g)
						if bool(op.get("torna_se_ko", false)) and not viva(p) and str(ctx.get("carta", "")) != "":
							var gg3 = s["giocatori"][g]
							if ctx["carta"] in gg3["scarti"]:
								gg3["scarti"].erase(ctx["carta"])
								gg3["mano"].append(ctx["carta"])
								_nota(s, "La carta torna in mano a %s." % gg3["nome"])
					"cura":
						var prima = int(p["pv"])
						p["pv"] = min(int(p["pvmax"]), prima + n)
						if int(p["pv"]) > prima:
							_nota(s, "%s recupera %d." % [p["nome"], int(p["pv"]) - prima], {"k": "cura", "p": pid, "n": int(p["pv"]) - prima})
					"stato":
						var nome = str(op["nome"])
						p["stati"][nome] = {"n": n, "scade": str(op.get("scade", SCADENZE.get(nome, "inizio")))}
						_nota(s, "%s: %s." % [p["nome"], nome], {"k": "stato", "p": pid, "nome": nome})
					"muovi":
						s["pila"].append({"t": "sposta_fx", "g": g, "p": pid, "n": n, "esatto": bool(op.get("esatto", false)), "attraversa": bool(op.get("attraversa", false)), "danno_att": int(op.get("danno_att", 0))})
					"piazza":
						if _fermi(s):
							continue
						var nodi = _nodi_piazza(s, str(op.get("dove", "ovunque")), p, ctx)
						if not nodi.is_empty():
							s["pila"].append({"t": "schiera", "p": pid, "nodi": nodi, "chi": g})


## Furgone da festa: 2 danni a un avversario che il combattente mosso ha attraversato
## (un avversario su uno dei percorsi più brevi fra partenza e arrivo).
func _danno_attraversati(s: Dictionary, f: Dictionary, da: String, a: String) -> void:
	var g = int(f["g"])
	var tot = distanza(s, da, a)
	var cand = []
	for q in s["pedine"]:
		if not viva(q) or q.get("riserva", false) or not nemici(s, g, int(q["g"])):
			continue
		var x = str(q["nodo"])
		if x != da and x != a and distanza(s, da, x) + distanza(s, x, a) == tot:
			cand.append(int(q["id"]))
	if cand.is_empty():
		return
	var ctx = {"g": g, "p": int(_eroe(s, g)["id"])}
	var op = {"op": "danno", "n": int(f["danno_att"])}
	if bool(f.get("tutti", false)):
		for cq in cand:
			var op2 = op.duplicate(true)
			op2["a"] = "pid:%d" % int(cq)
			_spingi_fx(s, [op2], ctx)
	elif cand.size() == 1:
		op["a"] = "pid:%d" % cand[0]
		_spingi_fx(s, [op], ctx)
	else:
		s["pila"].append({"t": "bersaglio", "op": op, "ctx": ctx, "cand": cand})


func _g_avv(s: Dictionary, ctx: Dictionary) -> int:
	if int(ctx.get("avv", -1)) >= 0:
		return int(s["pedine"][int(ctx["avv"])]["g"])
	# fuori dal combattimento: l'avversario con più carte in mano
	var best = -1
	for j in s["giocatori"].size():
		if nemici(s, int(ctx["g"]), j) and not s["giocatori"][j]["fuori"]:
			if best < 0 or s["giocatori"][j]["mano"].size() > s["giocatori"][best]["mano"].size():
				best = j
	return best


func _bersagli(s: Dictionary, sel: String, ctx: Dictionary) -> Array:
	var g = int(ctx["g"])
	var io = int(ctx.get("p", -1))
	var out = []
	if sel.begins_with("pid:"):
		return [int(sel.substr(4))]
	if sel.begins_with("nemici_segn:"):
		var tps = sel.get_slice(":", 1)
		for q in s["pedine"]:
			if viva(q) and nemici(s, g, int(q["g"])) and not q.get("riserva", false):
				var qn = str(q["nodo"])
				var vic = segn_ha(s, tps, qn)
				for v in vicini(s, qn):
					if segn_ha(s, tps, v):
						vic = true
				if vic:
					out.append(int(q["id"]))
		return out
	match sel:
		"io":
			if io >= 0:
				out.append(io)
		"avv":
			if int(ctx.get("avv", -1)) >= 0:
				out.append(int(ctx["avv"]))
		"eroe":
			out.append(int(_eroe(s, g)["id"]))
		"eroe_avv":
			var gea = _g_avv(s, ctx)
			if gea >= 0:
				out.append(int(_eroe(s, gea)["id"]))
		"gregari":
			for p in s["pedine"]:
				if int(p["g"]) == g and p["tipo"] == "gregario" and viva(p):
					out.append(int(p["id"]))
		"alleati":
			for p in s["pedine"]:
				if int(p["g"]) == g and viva(p):
					out.append(int(p["id"]))
		"nemici_adiacenti", "nemici_zona", "nemici":
			if io < 0:
				return out
			var qui = s["pedine"][io]["nodo"]
			if str(qui) == "" or not viva(s["pedine"][io]):
				return out
			for p in s["pedine"]:
				if viva(p) and nemici(s, g, int(p["g"])):
					if sel == "nemici" or (sel == "nemici_adiacenti" and adiacenti(s, qui, p["nodo"])) \
							or (sel == "nemici_zona" and stessa_zona(s, qui, p["nodo"])):
						out.append(int(p["id"]))
	return out


func _candidati(s: Dictionary, sel: String, ctx: Dictionary) -> Array:
	if sel.begins_with("scelta_nemico_accerchiato"):
		return _accerchiati(s, int(ctx["g"]), int(sel.get_slice(":", 1)) if ":" in sel else 4)
	match sel:
		"scelta_nemico":
			return _bersagli(s, "nemici", ctx)
		"scelta_nemico_zona":
			return _bersagli(s, "nemici_zona", ctx)
		"scelta_nemico_adiacente":
			return _bersagli(s, "nemici_adiacenti", ctx)
		"scelta_alleato":
			return _bersagli(s, "alleati", ctx)
		"scelta_qualsiasi":
			var tutti = []
			for q in s["pedine"]:
				if viva(q):
					tutti.append(int(q["id"]))
			return tutti
		"scelta_combattenti":
			var out = []
			for k in ["p", "avv"]:
				var q = int(ctx.get(k, -1))
				if q >= 0 and viva(s["pedine"][q]):
					out.append(q)
			return out
		"scelta_zona_avv":
			var out2 = []
			var av = int(ctx.get("avv", -1))
			if av < 0 or not viva(s["pedine"][av]):
				return out2
			for q in s["pedine"]:
				if viva(q) and nemici(s, int(ctx["g"]), int(q["g"])) and stessa_zona(s, s["pedine"][av]["nodo"], q["nodo"]):
					out2.append(int(q["id"]))
			return out2
		"scelta_adiacente":
			var out3 = []
			var io = int(ctx.get("p", -1))
			if io < 0 or not viva(s["pedine"][io]):
				return out3
			for q in s["pedine"]:
				if viva(q) and int(q["id"]) != io and adiacenti(s, s["pedine"][io]["nodo"], q["nodo"]):
					out3.append(int(q["id"]))
			return out3
	return []


# ───────────────────────── fine turno e vittoria ─────────────────────────

func _fine_turno(s: Dictionary, f: Dictionary) -> void:
	var g = int(s["turno"]["g"])
	var passo = int(f["passo"])
	f["passo"] = passo + 1
	match passo:
		0:
			_innesca(s, g, "fine_turno", {})
		1:
			var ecc = s["giocatori"][g]["mano"].size() - _lim_mano(s, g, "limite_mano")
			if ecc > 0:
				s["pila"].append({"t": "scarta", "g": g, "n": ecc})
		_:
			s["pila"].pop_back()
			_scadi(s, g, "fine")
			var fr_nastro = _nastro(s)
			var gfv = s["giocatori"][g]
			if gfv.has("vaso"):
				gfv["vaso"]["mazzo"].append_array(gfv["vaso"]["riv"])
				gfv["vaso"]["riv"] = []
				gfv["vaso"]["speranza"] = false
				_mescola(s, gfv["vaso"]["mazzo"])
			gfv["fatica"] = 0
			var n = s["giocatori"].size()
			var prossimo = g
			for _k in n:
				prossimo = (prossimo + 1) % n
				if not s["giocatori"][prossimo]["fuori"]:
					break
			s["turno"]["g"] = prossimo
			s["turno"]["n"] = int(s["turno"]["n"]) + 1
			if int(s["regole"]["turni_max"]) > 0 and int(s["turno"]["n"]) > int(s["regole"]["turni_max"]) * n:
				_stallo(s)
				return
			s["pila"].append({"t": "inizio_turno"})
			if not fr_nastro.is_empty():
				s["pila"].append(fr_nastro)


func _stallo(s: Dictionary) -> void:
	# troppo lunga: vince la squadra con gli eroi messi meglio
	var punti = {}
	for p in s["pedine"]:
		if p["tipo"] == "eroe":
			var sq = str(s["giocatori"][int(p["g"])]["squadra"])
			punti[sq] = float(punti.get(sq, 0.0)) + float(max(0, int(p["pv"]))) / float(p["pvmax"])
	var best = ""
	for sq in punti:
		if best == "" or punti[sq] > punti[best]:
			best = sq
	s["vincitore"] = int(best)
	s["fine"] = "stallo"
	_nota(s, "Il duello si trascina troppo: vince ai punti la squadra messa meglio.")


func _verifica_fine(s: Dictionary) -> void:
	var vive = {}
	for j in s["giocatori"].size():
		var gj = s["giocatori"][j]
		var e = _eroe(s, j)
		var dentro = viva(e) or bool(gj.get("resur", false))
		if str(s["regole"]["vittoria"]) == "tutti" or bool(def_comb(s, j).get("tutti_eroi", false)):
			dentro = false
			for p in s["pedine"]:
				if int(p["g"]) == j and viva(p):
					dentro = true
		if not dentro and not gj["fuori"]:
			gj["fuori"] = true
			for p in s["pedine"]:
				if int(p["g"]) == j:
					p["nodo"] = ""
			_nota(s, "%s è fuori dal duello." % gj["nome"])
		if not gj["fuori"]:
			vive[int(gj["squadra"])] = true
	if vive.size() <= 1 and int(s["vincitore"]) < 0:
		s["vincitore"] = int(vive.keys()[0]) if vive.size() == 1 else 0
		s["fine"] = "vittoria"
		var nomi = []
		for gj in s["giocatori"]:
			if int(gj["squadra"]) == int(s["vincitore"]):
				nomi.append(gj["nome"])
		_nota(s, "Vittoria di %s!" % " e ".join(nomi), {"k": "fine"})


# ───────────────────────── mattoni ─────────────────────────

## Movimento effettivo: alcune abilità lo alzano a certe condizioni (Eredin infuriato).
func _mov_di(s: Dictionary, p: Dictionary) -> int:
	var m_ = int(p["mov"])
	if p["tipo"] == "eroe" and int(p["g"]) >= 0:
		for ab in def_comb(s, int(p["g"])).get("abilita", []):
			if ab.has("mov_se"):
				var ms = ab["mov_se"]
				if _cond(s, ms.get("se", {}), {"g": int(p["g"]), "p": int(p["id"]), "avv": -1}):
					m_ = maxi(m_, int(ms["mov"]))
	return m_


## Aggiunge il valore di scatto al lato giusto; se gli effetti dell'attacco sono stati annullati lo scatto non conta (Re Artù).
func _aggiungi_scatto(s: Dictionary, f: Dictionary, v: int) -> void:
	var cb = s["comb"]
	if str(f.get("lato", "a")) == "d":
		cb["vd"] = int(cb["vd"]) + v
	elif not bool(cb.get("annulla_a", false)):
		cb["va"] = int(cb["va"]) + v


## Vero se una delle abilità del combattente ha quella chiave a vero.
func _ha_flag(s: Dictionary, g: int, chiave: String) -> bool:
	for ab in def_comb(s, g).get("abilita", []):
		if bool(ab.get(chiave, false)):
			return true
	return false


## Elektra risorge: rimescola gli scarti nel mazzo e rimette lei e la Mano, ognuno in una zona diversa.
func _resurrezione(s: Dictionary, g: int) -> void:
	var gj = s["giocatori"][g]
	gj["resur"] = false
	gj["mazzo"].append_array(gj["scarti"])
	gj["scarti"] = []
	_mescola(s, gj["mazzo"])
	var pids = []
	for q in s["pedine"]:
		if int(q["g"]) == g and q.get("resur", false) and q["tipo"] == "eroe":
			pids.append(int(q["id"]))
	for q in s["pedine"]:
		if int(q["g"]) == g and q.get("resur", false) and q["tipo"] != "eroe":
			pids.append(int(q["id"]))
	_nota(s, "%s risorge: gli scarti tornano nel mazzo." % s["pedine"][pids[0]]["nome"])
	s["pila"].append({"t": "resur", "g": g, "pids": pids, "i": 0, "zone": []})


func _eroe(s: Dictionary, g: int) -> Dictionary:
	for p in s["pedine"]:
		if int(p["g"]) == g and p["tipo"] == "eroe":
			return p
	return {}


func _gregari_vivi(s: Dictionary, g: int) -> int:
	var n = 0
	for p in s["pedine"]:
		if int(p["g"]) == g and p["tipo"] == "gregario" and viva(p):
			n += 1
	return n


func _gregari_adiacenti(s: Dictionary, g: int, nodo: String) -> int:
	var n = 0
	for p in s["pedine"]:
		if int(p["g"]) == g and p["tipo"] == "gregario" and viva(p) and adiacenti(s, nodo, p["nodo"]):
			n += 1
	return n


func _gregari_in_zona(s: Dictionary, g: int, nodo: String) -> int:
	if nodo == "":
		return 0
	var n = 0
	for p in s["pedine"]:
		if int(p["g"]) == g and p["tipo"] == "gregario" and viva(p) and stessa_zona(s, nodo, p["nodo"]):
			n += 1
	return n


## I combattenti avversari che hanno almeno `min` gregari di g adiacenti.
func _accerchiati(s: Dictionary, g: int, minimo: int) -> Array:
	var out = []
	for p in s["pedine"]:
		if viva(p) and nemici(s, g, int(p["g"])) and _gregari_adiacenti(s, g, p["nodo"]) >= minimo:
			out.append(int(p["id"]))
	return out


## Il primo gregario del giocatore g che è ancora in riserva (e non è già in coda per entrare).
func _riserva(s: Dictionary, g: int, usati: Array) -> int:
	for p in s["pedine"]:
		if int(p["g"]) == g and p.get("riserva", false) and not (int(p["id"]) in usati):
			return int(p["id"])
	return -1


func _nodi_evoca(s: Dictionary, dove: String, pe: Dictionary) -> Array:
	var out = []
	var nodi = mappa(s)["nodi"]
	var ha_pos = not pe.is_empty() and viva(pe)
	for n in nodi:
		if occupante(s, n) >= 0:
			continue
		match dove:
			"adiacente":
				if ha_pos and adiacenti(s, pe["nodo"], n):
					out.append(n)
			"zona":
				if ha_pos and stessa_zona(s, pe["nodo"], n):
					out.append(n)
			_:
				out.append(n)
	return out


## Movimento extra da abilità: +1 per ogni carta di un gruppo (o con un certo inizio di nome) negli scarti o nelle mani avversarie.
func _bonus_mov(s: Dictionary, g: int) -> int:
	var tot = 0
	for ab in def_comb(s, g).get("abilita", []):
		if not ab.has("mov_per_carte"):
			continue
		var mp = ab["mov_per_carte"]
		var liste = []
		if str(mp.get("dove", "scarti")) == "scarti":
			liste.append(s["giocatori"][g]["scarti"])
		else:
			for j in s["giocatori"].size():
				if j != g:
					liste.append(s["giocatori"][j]["mano"])
		for l in liste:
			for c in l:
				var dc = def_carta(s, c)
				if str(mp.get("gruppo", "")) != "" and str(dc.get("gruppo", "")) == str(mp["gruppo"]):
					tot += 1
				elif str(mp.get("nome_inizia", "")) != "" and str(dc.get("nome", "")).begins_with(str(mp["nome_inizia"])):
					tot += 1
	return tot


func _fermi(s: Dictionary) -> bool:
	return bool(s["turno"].get("fermi", false))


func _partenza(s: Dictionary, p: Dictionary) -> String:
	return str(s["turno"].get("partenze", {}).get(str(p["id"]), p["nodo"]))


## Spazi in cui un effetto può piazzare una pedina.
func _nodi_piazza(s: Dictionary, dove: String, p: Dictionary, ctx: Dictionary) -> Array:
	var out = []
	var io = s["pedine"][int(ctx["p"])] if int(ctx.get("p", -1)) >= 0 else {}
	for n in mappa(s)["nodi"]:
		if occupante(s, n) >= 0:
			continue
		if dove.begins_with("segn:"):
			if segn_ha(s, dove.get_slice(":", 1), n):
				out.append(n)
			continue
		match dove:
			"zona":
				if viva(p) and stessa_zona(s, p["nodo"], n):
					out.append(n)
			"fuori_zona":
				if viva(p) and not stessa_zona(s, p["nodo"], n):
					out.append(n)
			"adiacente_io":
				if not io.is_empty() and viva(io) and adiacenti(s, io["nodo"], n):
					out.append(n)
			_:
				out.append(n)
	return out


## Spazi liberi raggiungibili con esattamente n passi senza ripassare dallo stesso spazio.
func _esatti(s: Dictionary, pid: int, n: int, attraversa: bool) -> Array:
	var p = s["pedine"][pid]
	var out = {}
	var pila = [[str(p["nodo"]), [str(p["nodo"])]]]
	var giri = 0
	while not pila.is_empty() and giri < 20000:
		giri += 1
		var cur = pila.pop_back()
		var nodo = cur[0]
		var via = cur[1]
		if via.size() - 1 == n:
			if occupante(s, nodo) < 0:
				out[nodo] = true
			continue
		for v in vicini_mov(s, nodo):
			if v in via:
				continue
			var o = occupante(s, v)
			if o >= 0 and o != pid and nemici(s, int(p["g"]), int(s["pedine"][o]["g"])) and not attraversa:
				continue
			pila.append([v, via + [v]])
	return out.keys()


func _alleati_adiacenti(s: Dictionary, g: int, nodo: String, escluso: int) -> int:
	var n = 0
	for p in s["pedine"]:
		if int(p["g"]) == g and viva(p) and int(p["id"]) != escluso and adiacenti(s, nodo, p["nodo"]):
			n += 1
	return n


func _stato(p: Dictionary, nome: String) -> int:
	if p["stati"].has(nome):
		return int(p["stati"][nome]["n"])
	return 0


func _scadi(s: Dictionary, g: int, quando: String) -> void:
	for p in s["pedine"]:
		if int(p["g"]) == g:
			for nome in p["stati"].keys():
				if str(p["stati"][nome]["scade"]) == quando:
					p["stati"].erase(nome)


func _danno(s: Dictionary, pid: int, n: int, da_g: int) -> void:
	if n <= 0:
		return
	var p = s["pedine"][pid]
	if not viva(p):
		return
	if p["tipo"] == "eroe" and not bool(p.get("_scudo_ok", false)):
		for abs_ in def_comb(s, int(p["g"])).get("abilita", []):
			if abs_.has("scudo_gregari"):
				var arc = []
				var tot = 0
				for q in s["pedine"]:
					if int(q["g"]) == int(p["g"]) and q["tipo"] != "eroe" and viva(q) and not q.get("riserva", false) \
							and stessa_zona(s, str(p["nodo"]), str(q["nodo"])):
						arc.append(int(q["id"]))
						tot += int(q["pv"])
				if not arc.is_empty():
					s["pila"].append({"t": "scudo", "p": pid, "n": n, "da": da_g, "arc": arc, "max": min(n, tot)})
					return
	if p["tipo"] == "eroe" and not bool(s.get("_danno_comb", false)):
		for abi in def_comb(s, int(p["g"])).get("abilita", []):
			for ex in abi.get("extra", []):
				if str(ex.get("immune_non_comb", "")) != "" and str(s["giocatori"][int(p["g"])].get("postura", "")) == str(ex["immune_non_comb"]):
					_nota(s, "%s non subisce danni che non siano da combattimento." % p["nome"])
					return
	for abp in def_comb(s, int(p["g"])).get("abilita", []):
		if abp.has("postura_su_danno"):
			s["giocatori"][int(p["g"])]["postura"] = str(abp["postura_su_danno"])
	p["pv"] = max(0, int(p["pv"]) - n)
	if da_g >= 0:
		s["stat"]["danni"][da_g] = int(s["stat"]["danni"][da_g]) + n
	_nota(s, "%s subisce %d." % [p["nome"], n], {"k": "danno", "p": pid, "n": n})
	if p["tipo"] == "eroe":
		for abr in def_comb(s, int(p["g"])).get("abilita", []):
			if abr.has("ris_su_danno") and (not bool(abr["ris_su_danno"].get("solo_comb", false)) or bool(s.get("_danno_comb", false))):
				var rd = abr["ris_su_danno"]
				_ris_aggiungi(s, int(p["g"]), str(rd["risorsa"]), int(rd.get("n", 1)), int(rd.get("max", 99)))
	if int(p["pv"]) <= 0 and p["tipo"] == "eroe" and _ha_flag(s, int(p["g"]), "resurrezione") and not bool(s["giocatori"][int(p["g"])].get("resur_usata", false)):
		# Elektra: la prima volta non è sconfitta, esce dal tabellone con la Mano e risorge al turno dopo
		var gr = int(p["g"])
		s["giocatori"][gr]["resur_usata"] = true
		s["giocatori"][gr]["resur"] = true
		p["pv"] = int(p["pvmax"])
		p["nodo"] = ""
		for q in s["pedine"]:
			if int(q["g"]) == gr and (q["tipo"] == "eroe" or (int(q["pv"]) > 0 and q["nodo"] != "")):
				q["nodo"] = ""
				q["resur"] = true
		_nota(s, "%s non è sconfitta: lascia il tabellone con la Mano e risorgerà." % p["nome"], {"k": "ko", "p": pid})
		return
	if int(p["pv"]) <= 0:
		_nota(s, "%s è sconfitto." % p["nome"], {"k": "ko", "p": pid})
		p["nodo"] = ""
		if p["tipo"] != "eroe":
			for abk in def_comb(s, int(p["g"])).get("abilita", []):
				if abk.has("su_gregario_ko"):
					_spingi_fx(s, abk["su_gregario_ko"], {"g": int(p["g"]), "p": int(_eroe(s, int(p["g"])).get("id", -1)), "avv": -1, "carta": "", "abil": abk["nome"], "lato": ""})
		if p.get("ricicla", false):
			p["riserva"] = true
			p["pv"] = int(p["pvmax"])
		_verifica_fine(s)


# ───────────────────────── segnalini sul tabellone ─────────────────────────

func segn_ha(s: Dictionary, tipo: String, nodo: String) -> bool:
	return nodo != "" and s["segn"].has(tipo) and nodo in s["segn"][tipo]


func _segn_metti(s: Dictionary, tipo: String, nodo: String) -> void:
	if nodo == "" or segn_ha(s, tipo, nodo):
		return
	if not s["segn"].has(tipo):
		s["segn"][tipo] = []
	s["segn"][tipo].append(nodo)
	_nota(s, "Segnalino %s piazzato." % tipo)


func _segn_conta(s: Dictionary, tipo: String) -> int:
	return s["segn"][tipo].size() if s["segn"].has(tipo) else 0


## All'inizio della prima partita: segnalini di partenza di alcuni eroi (la nebbia dell'Uomo Invisibile).
func _segn_inizio(s: Dictionary) -> void:
	if bool(s["segn_pronto"]):
		return
	s["segn_pronto"] = true
	for g in s["giocatori"].size():
		var e = _eroe(s, g)
		if not viva(e):
			continue
		for ab in def_comb(s, g).get("abilita", []):
			if not ab.has("segn_inizio"):
				continue
			var si = ab["segn_inizio"]
			var cand = []
			for n in mappa(s)["nodi"]:
				if stessa_zona(s, str(e["nodo"]), n):
					cand.append(n)
			for _k in int(si.get("n", 1)):
				if cand.is_empty():
					break
				var i = _caso(s, cand.size())
				_segn_metti(s, str(si["tipo"]), cand[i])
				cand.remove_at(i)


func _nodi_segn(s: Dictionary, dove: String, ctx: Dictionary) -> Array:
	var out = []
	var io = s["pedine"][int(ctx["p"])] if int(ctx.get("p", -1)) >= 0 else {}
	var av = s["pedine"][int(ctx["avv"])] if int(ctx.get("avv", -1)) >= 0 else {}
	match dove.trim_prefix("scelta_"):
		"io":
			if not io.is_empty() and viva(io):
				out.append(str(io["nodo"]))
		"alleati_mossi":
			for q in s["pedine"]:
				if int(q["g"]) == int(ctx["g"]) and viva(q) and not q.get("riserva", false) and _partenza(s, q) != str(q["nodo"]):
					out.append(str(q["nodo"]))
		"avv":
			if not av.is_empty() and viva(av):
				out.append(str(av["nodo"]))
		"io_e_adiacenti":
			if not io.is_empty() and viva(io):
				out.append(str(io["nodo"]))
				out.append_array(vicini(s, str(io["nodo"])))
		"adiacenti_io_o_alleato":
			for q in s["pedine"]:
				if int(q["g"]) == int(ctx["g"]) and viva(q) and not q.get("riserva", false):
					for v in vicini(s, str(q["nodo"])):
						if not (v in out):
							out.append(v)
		"zona_io":
			if not io.is_empty() and viva(io):
				for n in mappa(s)["nodi"]:
					if stessa_zona(s, str(io["nodo"]), n):
						out.append(n)
		"alleato_gregario":
			for q in s["pedine"]:
				if int(q["g"]) == int(ctx["g"]) and viva(q) and q["tipo"] != "eroe" and not q.get("riserva", false):
					out.append(str(q["nodo"]))
					break
		_:
			for n in mappa(s)["nodi"]:
				out.append(n)
	return out


## Santa's Workshop: a fine di ogni turno chi sta sul nastro avanza di uno spazio (se è libero);
## dall'ultimo spazio si finisce in uno spazio libero a scelta del cesto dei regali.
func _nastro(s: Dictionary) -> Dictionary:
	var N = mappa(s).get("nastro", [])
	if N.is_empty():
		return {}
	var zona = str(mappa(s).get("nastro_zona", ""))
	var nodi = mappa(s)["nodi"]
	var si_muove = {}
	var ult = str(N[N.size() - 1])
	var po = occupante(s, ult)
	var cesto = []
	for n in nodi:
		if zona in nodi[n]["zone"] and occupante(s, n) < 0:
			cesto.append(n)
	if po >= 0 and not cesto.is_empty():
		si_muove[ult] = true
	for i in range(N.size() - 2, -1, -1):
		var a = str(N[i])
		var b = str(N[i + 1])
		if occupante(s, a) < 0:
			continue
		var ob = occupante(s, b)
		if ob < 0 or si_muove.has(b):
			si_muove[a] = true
	# prima chi esce dal nastro, poi gli altri, tutti insieme
	var spostati = []
	for i in range(N.size() - 2, -1, -1):
		var a2 = str(N[i])
		if si_muove.has(a2):
			spostati.append([occupante(s, a2), str(N[i + 1])])
	var pe_fine = po if si_muove.has(ult) else -1
	if pe_fine >= 0:
		s["pedine"][pe_fine]["nodo"] = ""
	for m in spostati:
		s["pedine"][int(m[0])]["nodo"] = str(m[1])
		_nota(s, "Il nastro porta %s avanti." % s["pedine"][int(m[0])]["nome"])
	if pe_fine >= 0:
		_nota(s, "Il nastro porta %s nel cesto dei regali." % s["pedine"][pe_fine]["nome"])
		return {"t": "schiera", "p": pe_fine, "nodi": cesto, "chi": int(s["pedine"][pe_fine]["g"])}
	return {}


func _sciagure(s: Dictionary, g: int) -> Array:
	for ab in def_comb(s, g).get("abilita", []):
		if ab.has("sciagure"):
			return ab["sciagure"]
	return []


func _tesoro(s: Dictionary, bb: int) -> int:
	# i dobloni sono 3 in tutto: quelli sullo Scrigno sono quelli che Barbanera non ha
	return maxi(0, 3 - _ris(s, bb, "dobloni"))


func _ris(s: Dictionary, g: int, nome: String) -> int:
	return int(s["giocatori"][g]["ris"].get(nome, 0))


func _ris_aggiungi(s: Dictionary, g: int, nome: String, n: int, massimo: int = 99) -> void:
	var gg = s["giocatori"][g]
	var nuovo = clampi(int(gg["ris"].get(nome, 0)) + n, 0, massimo)
	if nuovo != int(gg["ris"].get(nome, 0)):
		gg["ris"][nome] = nuovo
		_nota(s, "%s: %s %d." % [gg["nome"], nome, nuovo])


func _pesca(s: Dictionary, g: int, n: int, fatica: bool) -> void:
	var gg = s["giocatori"][g]
	if g in s["turno"].get("no_pesca", []):
		return
	for _k in n:
		if gg["mazzo"].is_empty():
			if fatica and int(s["regole"]["danno_fatica"]) > 0:
				s["stat"]["fatica"] = int(s["stat"]["fatica"]) + 1
				_nota(s, "%s non ha più carte: la fatica si fa sentire." % gg["nome"])
				# regola ufficiale: la fatica colpisce ogni pedina del giocatore, gregari compresi
				var ids = []
				for p in s["pedine"]:
					if int(p["g"]) == g and viva(p):
						ids.append(int(p["id"]))
				for pid in ids:
					_danno(s, pid, int(s["regole"]["danno_fatica"]), -1)
					if finita(s):
						return
			continue
		gg["mano"].append(gg["mazzo"].pop_back())


func _scarta(s: Dictionary, g: int, c: String) -> void:
	var gg = s["giocatori"][g]
	gg["mano"].erase(c)
	if bool(def_carta(s, c).get("tranello", false)):
		var lk = _loki_di(s, g)
		if lk >= 0 and lk != g:
			s["giocatori"][lk]["mano"].append(c)
			_nota(s, "%s riprende il Tranello scartato." % s["giocatori"][lk]["nome"])
			return
	gg["scarti"].append(c)


func _mescola(s: Dictionary, a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j = _caso(s, i + 1)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


func _caso(s: Dictionary, n: int) -> int:
	s["rng"] = (int(s["rng"]) * 1103515245 + 12345) & 0x7fffffff
	return (int(s["rng"]) >> 8) % max(1, n)


func _nota(s: Dictionary, testo: String, ev: Dictionary = {}) -> void:
	var r = {"t": testo}
	if not ev.is_empty():
		r["e"] = ev
	s["diario"].append(r)
	s["nd"] = int(s["nd"]) + 1
	if s["diario"].size() > 60:
		s["diario"].pop_front()


func _conta(s: Dictionary, k: String) -> void:
	s["stat"]["azioni"][k] = int(s["stat"]["azioni"].get(k, 0)) + 1


func _conta_carta(s: Dictionary, d: String) -> void:
	s["stat"]["carte"][d] = int(s["stat"]["carte"].get(d, 0)) + 1


## Dopo un passaggio da JSON i numeri tornano decimali: li rimette interi.
static func normalizza(v):
	if v is float and v == floor(v):
		return int(v)
	if v is Array:
		for i in v.size():
			v[i] = normalizza(v[i])
	elif v is Dictionary:
		for k in v:
			v[k] = normalizza(v[k])
	return v
