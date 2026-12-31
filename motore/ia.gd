class_name IA
extends RefCounted
## Giocatore artificiale a quattro livelli.
## Non legge mai lo stato vero: ragiona solo su copie «determinizzate» (Motore.determinizza),
## in cui le carte che non può conoscere sono rimescolate fra quelle non ancora viste.
## Quindi conta le carte uscite, ma non sbircia mani e mazzi.
##   0 Principiante: sceglie con un po' di buon senso e molto caso.
##   1 Intermedio:   prova ogni scelta e guarda come finisce il proprio turno.
##   2 Maestro:      più campioni delle carte nascoste e guarda anche la risposta avversaria.
## Lo stile (aggressività, prudenza, gusto per la distanza) viene dalla scheda del combattente.

const NOMI := ["Principiante", "Intermedio", "Maestro"]
const CAMPIONI := [0, 1, 8]
const ORIZZONTE := [0, 1, 2]

var m: Motore
var conta := 0
## Pesi della valutazione (si possono cambiare per le prove di taratura: vedi strumenti/simula.gd, p_nome=valore)
var P := {"mano": 0.45, "mazzo": 0.03, "att": 0.5, "esp_eroe": 0.45, "esp_gr": 0.12, "vic": 0.12,
	"eroe_pv": 12.0, "dif_p": 35.0, "dif_resta": 25.0, "bv": 1.2, "strat": 1.6, "mano_poca": 1.5, "elimina": 2.0, "eroe_base": 4.0, "gr_pv": 2.0, "gr_base": 0.6, "morto": 14.0}


func _init(motore: Motore) -> void:
	m = motore


func scegli(s: Dictionary, livello: int) -> int:
	livello = clampi(livello, 0, NOMI.size() - 1)  # i salvataggi vecchi avevano un livello in più
	var opz = m.opzioni(s)
	if opz.size() <= 1:
		return 0
	var g = int(s["attesa"]["g"])
	conta += 1
	var seme = int(s["rng"]) + conta * 7919 + int(s["seq"]) * 31
	var d = m.determinizza(s, g, seme)
	d["diario"] = []
	if livello <= 0:
		if _dado(d, 100) < 45:
			return _dado(d, opz.size())
		return _rapida(d)
	var tipo = str(s["attesa"]["tipo"])
	if tipo in ["azione", "difesa"]:
		return _monte_carlo(s, g, livello, seme)
	if tipo in ["mov", "sposta_fx", "bersaglio", "schiera", "resur"]:
		return _migliore_statica(d, g)
	return _rapida(d)


## Un consiglio in parole, per il tutorial e per chi impara.
func consiglio(s: Dictionary) -> String:
	var opz = m.opzioni(s)
	if opz.is_empty():
		return ""
	var i = scegli(s, 1)
	return descrivi(s, opz[i])


func descrivi(s: Dictionary, o: Dictionary) -> String:
	match str(o["t"]):
		"manovra":
			return "Manovra: peschi una carta e ti rimetti in posizione."
		"attacco":
			return "Attacca %s con %s usando %s." % [s["pedine"][int(o["b"])]["nome"], s["pedine"][int(o["p"])]["nome"], m.def_carta(s, o["c"])["nome"]]
		"strat":
			return "Gioca lo stratagemma %s." % m.def_carta(s, o["c"])["nome"]
		"abilita":
			return "Usa l'abilità speciale del tuo eroe."
		"difendi":
			return "Difenditi con %s." % m.def_carta(s, o["c"])["nome"]
		"nessuna":
			return "Non difenderti: tieni le carte per dopo."
		"sposta":
			return "Sposta %s." % s["pedine"][int(o["p"])]["nome"]
		"fine_mov", "resta":
			return "Resta dove sei."
		"potenzia":
			return "Scarta %s per muoverti di più." % m.def_carta(s, o["c"])["nome"]
		"scarta":
			return "Scarta %s." % m.def_carta(s, o["c"])["nome"]
	return "Prosegui."


# ───────────────────────── Monte Carlo ─────────────────────────

func _monte_carlo(s: Dictionary, g: int, livello: int, seme: int) -> int:
	var opz = m.opzioni(s)
	var n = int(CAMPIONI[livello])
	var somma = []
	somma.resize(opz.size())
	somma.fill(0.0)
	var fine_n = int(s["turno"]["n"]) + int(ORIZZONTE[livello])
	for k in n:
		var base = m.determinizza(s, g, seme + k * 104729)
		base["diario"] = []
		for i in opz.size():
			var d = base.duplicate(true)
			m.applica(d, i)
			var passi = 0
			while not m.finita(d) and int(d["turno"]["n"]) < fine_n and passi < 90:
				m.applica(d, _rapida(d))
				passi += 1
			somma[i] += valuta(d, g)
	var best = 0
	for i in opz.size():
		if somma[i] > somma[best]:
			best = i
	return best


func _migliore_statica(d: Dictionary, g: int) -> int:
	var opz = m.opzioni(d)
	var best = 0
	var bv = -1e9
	for i in opz.size():
		if str(opz[i]["t"]) in ["apri_porta", "chiudi_porta"]:
			continue  # porte: l'IA non le usa
		var c = d.duplicate(true)
		m.applica(c, i)
		var v = valuta(c, g) + float(_dado(d, 10)) * 0.001
		if v > bv:
			bv = v
			best = i
	return best


# ───────────────────────── valutazione ─────────────────────────

## Quanto è buona la posizione per la squadra di `g` (positivo = meglio).
func valuta(d: Dictionary, g: int) -> float:
	var sq = int(d["giocatori"][g]["squadra"])
	if int(d["vincitore"]) >= 0:
		return 100.0 if int(d["vincitore"]) == sq else -100.0
	var stile = m.def_comb(d, g).get("ia", {})
	var aggr = float(stile.get("aggressivita", 1.0))
	var prud = float(stile.get("prudenza", 1.0))
	var v = 0.0
	for p in d["pedine"]:
		if not m.viva(p):
			if p["tipo"] == "eroe":
				v += -float(P["morto"]) if int(d["giocatori"][int(p["g"])]["squadra"]) == sq else float(P["morto"]) * aggr
			continue
		var mio = int(d["giocatori"][int(p["g"])]["squadra"]) == sq
		var peso = float(P["eroe_pv"]) if p["tipo"] == "eroe" else float(P["gr_pv"])
		var quota = float(p["pv"]) / float(p["pvmax"])
		var val = peso * quota + (float(P["eroe_base"]) if p["tipo"] == "eroe" else float(P["gr_base"]))
		val += 0.25 * m._stato(p, "guardia") - 0.3 * m._stato(p, "vulnerabile")
		v += val * (prud if mio else aggr) * (1.0 if mio else -1.0)
	for j in d["giocatori"].size():
		var gj = d["giocatori"][j]
		if gj["fuori"]:
			continue
		var segno = 1.0 if int(gj["squadra"]) == sq else -1.0
		v += segno * (float(P["mano"]) * min(gj["mano"].size(), 8) + float(P["mazzo"]) * gj["mazzo"].size())
	v += _posizione(d, g, sq, stile)
	return v


func _posizione(d: Dictionary, g: int, sq: int, stile: Dictionary) -> float:
	var v = 0.0
	var aggr = float(stile.get("aggressivita", 1.0))
	var prud = float(stile.get("prudenza", 1.0))
	var lontano = int(stile.get("distanza", 0)) > 0
	for p in d["pedine"]:
		if not m.viva(p) or int(d["giocatori"][int(p["g"])]["squadra"]) != sq:
			continue
		var vicino = 99
		for q in d["pedine"]:
			if not m.viva(q) or int(d["giocatori"][int(q["g"])]["squadra"]) == sq:
				continue
			var dist = m.distanza(d, p["nodo"], q["nodo"])
			var peso_q = 1.0 if q["tipo"] == "eroe" else 0.35
			if q["tipo"] == "eroe":
				vicino = min(vicino, dist)
			if m.puo_attaccare(d, p, q):
				v += float(P["att"]) * aggr * peso_q
			if m.puo_attaccare(d, q, p):
				v -= (float(P["esp_eroe"]) if p["tipo"] == "eroe" else float(P["esp_gr"])) * prud * (1.4 if (lontano and p["dist"] and dist <= 1) else 1.0)
		if vicino < 99 and not (lontano and p["dist"]):
			v -= float(P["vic"]) * aggr * float(vicino)
	return v


# ───────────────────────── politica rapida ─────────────────────────
## Scelta veloce e sensata senza previsioni: è il Principiante «lucido» e il motore delle previsioni.

func _rapida(d: Dictionary) -> int:
	var opz = m.opzioni(d)
	if opz.size() <= 1:
		return 0
	var g = int(d["attesa"]["g"])
	match str(d["attesa"]["tipo"]):
		"azione":
			var best = 0
			var bv = float(P["bv"]) + float(_dado(d, 10)) * 0.1
			if d["giocatori"][g]["mano"].size() <= 2:
				bv += float(P["mano_poca"])
			for i in opz.size():
				var o = opz[i]
				var v = -1.0
				if o["t"] == "attacco":
					var c = m.def_carta(d, o["c"])
					var b = d["pedine"][int(o["b"])]
					v = float(c.get("val", 0)) * 0.6 + (1.5 if b["tipo"] == "eroe" else 0.4)
					if int(b["pv"]) <= int(c.get("val", 0)):
						v += float(P["elimina"]) if b["tipo"] == "eroe" else 0.8
					v += float(_dado(d, 10)) * 0.12
				elif o["t"] == "strat":
					v = float(P["strat"]) + float(_dado(d, 10)) * 0.15
				elif o["t"] == "abilita":
					v = 1.4 if d["giocatori"][g]["mano"].size() >= 4 else 0.2
				if v > bv:
					bv = v
					best = i
			return best
		"difesa":
			var cb = d["comb"]
			var dif = d["pedine"][int(cb["dif"])]
			var urgente = dif["tipo"] == "eroe" or _dado(d, 100) < int(P["dif_p"])
			if not urgente:
				return 0
			var best = 0
			var bv = -1.0
			for i in range(1, opz.size()):
				var c = m.def_carta(d, opz[i]["c"])
				var v = float(c.get("val", 0)) + float(_dado(d, 10)) * 0.1
				if v > bv:
					bv = v
					best = i
			if int(dif["pv"]) > 8 and _dado(d, 100) < int(P["dif_resta"]):
				return 0
			return best
		"potenzia":
			return 0
		"vaso":
			# continua finché la probabilità di arrivare a 3 piume è bassa
			var V = d["giocatori"][g]["vaso"]
			var sc = m._sciagure(d, g)
			var piume = 0
			for ix in V["riv"]:
				piume += int(sc[ix].get("piume", 0))
			var rischio = 0
			for ix2 in V["mazzo"]:
				if piume + int(sc[ix2].get("piume", 0)) >= 3:
					rischio += 1
			var pr = float(rischio) / float(maxi(1, V["mazzo"].size()))
			return 0 if pr < 0.2 else 1
		"riscatto":
			# paga più volentieri i riscatti da 1 doblone; ogni tanto lascia correre
			var prezzo = 1
			var fm = str(d["attesa"].get("msg", ""))
			if fm.begins_with("Pagare 2"):
				prezzo = 2
			return 0 if _dado(d, 100) < (70 if prezzo == 1 else 45) else 1
		"facolt":
			return 0
		"potenzia_att":
			# scarta la carta col miglior slancio solo se la mano è abbondante
			if d["giocatori"][g]["mano"].size() < 4:
				return 0
			var bi = 0
			var bs = 0
			for i in range(1, opz.size()):
				var sl = int(m.def_carta(d, opz[i]["c"]).get("slancio", 0))
				if sl > bs:
					bs = sl
					bi = i
			return bi
		"scegli_scarto":
			var bj = 0
			var bw = -1.0
			for i in opz.size():
				var c2 = m.def_carta(d, opz[i]["s"])
				var w = float(c2.get("val", 0)) + 0.6 * c2.get("fx", []).size()
				if w > bw:
					bw = w
					bj = i
			return bj
		"mov":
			return _muovi_rapido(d, g, opz)
		"scarta":
			var best = 0
			var bv = 99.0
			for i in opz.size():
				var c = m.def_carta(d, opz[i]["c"])
				var v = float(c.get("val", 0)) + 0.6 * c.get("fx", []).size()
				if v < bv:
					bv = v
					best = i
			return best
		"bersaglio":
			var best = 0
			var bv = -99.0
			for i in opz.size():
				var b = d["pedine"][int(opz[i]["b"])]
				var mio = not m.nemici(d, g, int(b["g"]))
				var v = (3.0 if b["tipo"] == "eroe" else 1.0) - float(b["pv"]) * 0.1
				if mio:
					v = float(int(b["pvmax"]) - int(b["pv"])) + (2.0 if b["tipo"] == "eroe" else 0.0)
				if v > bv:
					bv = v
					best = i
			return best
		"sposta_fx":
			var p = d["pedine"][int(opz[1]["p"])]
			if m.nemici(d, g, int(p["g"])):
				return _dado(d, opz.size())
			return _muovi_rapido(d, g, opz)
	return _dado(d, opz.size())


func _muovi_rapido(d: Dictionary, g: int, opz: Array) -> int:
	var stile = m.def_comb(d, g).get("ia", {})
	var lontano = int(stile.get("distanza", 0)) > 0
	var best = 0
	var bv = 0.0
	for i in range(1, opz.size()):
		var o = opz[i]
		if not o.has("p") or not o.has("n"):
			continue  # porte: l'IA non le usa
		var p = d["pedine"][int(o["p"])]
		var prima = _voto_nodo(d, g, p, p["nodo"], lontano)
		var dopo = _voto_nodo(d, g, p, o["n"], lontano)
		var v = dopo - prima + float(_dado(d, 10)) * 0.01
		if v > bv:
			bv = v
			best = i
	return best


func _voto_nodo(d: Dictionary, g: int, p: Dictionary, nodo: String, lontano: bool) -> float:
	var v = 0.0
	for q in d["pedine"]:
		if not m.viva(q) or not m.nemici(d, g, int(q["g"])):
			continue
		var dist = m.distanza(d, nodo, q["nodo"])
		var peso = 1.0 if q["tipo"] == "eroe" else 0.3
		if lontano and p["dist"]:
			if dist > 1 and m.stessa_zona(d, nodo, q["nodo"]):
				v += 2.0 * peso
			if dist <= 1:
				v -= 1.0 * peso
			v -= 0.05 * float(dist) * peso
		else:
			if dist <= 1 or (p["dist"] and m.stessa_zona(d, nodo, q["nodo"])):
				v += 2.0 * peso
			v -= 0.25 * float(dist) * peso
	return v


func _dado(d: Dictionary, n: int) -> int:
	return m._caso(d, n)
