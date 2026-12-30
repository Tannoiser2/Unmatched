class_name Contenuti
extends RefCounted
## Carica le espansioni e le fonde in un unico catalogo per il motore.
## Tre sorgenti, tutte con lo stesso formato JSON:
##   res://contenuti/<espansione>/espansione.json   contenuti originali distribuiti col gioco
##   user://importati/<espansione>/espansione.json  contenuti importati in locale (mai pubblicati)
##   <cartella del programma>/importati/…            lo stesso, se la cartella "importati" sta accanto al programma
##                                                   (o accanto all'app, su macOS): basta metterla lì
##   user://editor/<espansione>/espansione.json     contenuti creati con l'editor

const RADICI := ["res://contenuti", "user://importati", "user://editor"]
## Espansioni che si caricano ma non compaiono nelle scelte (i sei combattenti e le tre arene inventati).
const ESP_NASCOSTE := ["base"]


## Le cartelle da cui caricare le espansioni, comprese quelle accanto al programma.
static func radici() -> Array:
	var out = RADICI.duplicate()
	if not OS.has_feature("editor") and not OS.has_feature("web"):
		var base = OS.get_executable_path().get_base_dir()
		if base.ends_with(".app/Contents/MacOS"):
			base = base.get_base_dir().get_base_dir().get_base_dir()
		var accanto = base + "/importati"
		if DirAccess.dir_exists_absolute(accanto):
			out.append(accanto)
	return out


static func carica() -> Dictionary:
	var cat = {"carte": {}, "combattenti": {}, "mappe": {}, "espansioni": {}, "bozze": {}, "nascosti": {"combattenti": {}, "mappe": {}}}
	for radice in radici():
		var d = DirAccess.open(radice)
		if d == null:
			continue
		for nome in d.get_directories():
			var percorso = "%s/%s/espansione.json" % [radice, nome]
			var e = leggi_json(percorso)
			if e.is_empty():
				continue
			e["_cartella"] = "%s/%s" % [radice, nome]
			e["_modificabile"] = radice != "res://contenuti"
			fondi(cat, e)
	# i combattenti ancora da completare (valori delle carte mancanti) non si possono giocare: stanno a parte
	for id in cat["combattenti"].keys():
		if bool(cat["combattenti"][id].get("da_completare", false)):
			cat["bozze"][id] = cat["combattenti"][id]
			cat["combattenti"].erase(id)
	# le plance rilevate dall'immagine e non ancora corrette a mano restano nascoste
	for id in cat["mappe"].keys():
		if bool(cat["mappe"][id].get("da_completare", false)):
			cat["nascosti"]["mappe"][id] = cat["mappe"][id]
			cat["mappe"].erase(id)
	# i contenuti inventati per la prima versione non si scelgono più: restano solo per tutorial e prove
	for tipo in ["combattenti", "mappe"]:
		for id in cat[tipo].keys():
			if str(cat[tipo][id].get("esp", "")) in ESP_NASCOSTE:
				cat["nascosti"][tipo][id] = cat[tipo][id]
				cat[tipo].erase(id)
	# prima i combattenti completi (carte, abilità e regole tutte attive), poi gli altri
	var ordinati = {}
	for giro in [true, false]:
		for id in cat["combattenti"]:
			if bool(cat["combattenti"][id].get("effetti_completi", false)) == giro:
				ordinati[id] = cat["combattenti"][id]
	cat["combattenti"] = ordinati
	return cat


## Un combattente o una mappa per id, compresi quelli nascosti (tutorial, prove, editor).
static func comb(cat: Dictionary, id: String) -> Dictionary:
	if cat["combattenti"].has(id):
		return cat["combattenti"][id]
	return cat.get("nascosti", {}).get("combattenti", {}).get(id, cat.get("bozze", {}).get(id, {}))


static func mappa(cat: Dictionary, id: String) -> Dictionary:
	if cat["mappe"].has(id):
		return cat["mappe"][id]
	return cat.get("nascosti", {}).get("mappe", {}).get(id, {})


static func fondi(cat: Dictionary, e: Dictionary) -> void:
	var id = str(e.get("id", "senza_nome"))
	cat["espansioni"][id] = {"id": id, "nome": e.get("nome", id), "autore": e.get("autore", ""), "descrizione": e.get("descrizione", ""),
		"cartella": e.get("_cartella", ""), "modificabile": e.get("_modificabile", false),
		"carte": e.get("carte", {}).keys(), "combattenti": e.get("combattenti", {}).keys(), "mappe": e.get("mappe", {}).keys()}
	for tipo in ["carte", "combattenti", "mappe"]:
		var voci = e.get(tipo, {})
		for k in voci:
			var v = voci[k]
			v["esp"] = id
			v["id"] = k
			if e.has("_cartella"):
				v["_cartella"] = e["_cartella"]
			cat[tipo][k] = v


static func leggi_json(percorso: String) -> Dictionary:
	if not FileAccess.file_exists(percorso):
		return {}
	var f = FileAccess.open(percorso, FileAccess.READ)
	if f == null:
		return {}
	var v = JSON.parse_string(f.get_as_text())
	if v is Dictionary:
		return Motore.normalizza(v)
	return {}


static func scrivi_json(percorso: String, dati: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(percorso.get_base_dir())
	var pulito = dati.duplicate(true)
	for k in pulito.keys():
		if str(k).begins_with("_"):
			pulito.erase(k)
	for tipo in ["carte", "combattenti", "mappe"]:
		for k in pulito.get(tipo, {}):
			pulito[tipo][k].erase("_cartella")
			pulito[tipo][k].erase("esp")
	var f = FileAccess.open(percorso, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(pulito, " "))
	return true


## Controlla che un'espansione sia coerente: restituisce l'elenco dei problemi (vuoto = a posto).
static func verifica(cat: Dictionary) -> Array:
	var guai = []
	for id in cat["combattenti"]:
		var c = cat["combattenti"][id]
		var n = 0
		for v in c.get("mazzo", []):
			n += int(v["n"])
			if not cat["carte"].has(v["c"]):
				guai.append("%s: la carta «%s» non esiste" % [id, v["c"]])
		if n < 10:
			guai.append("%s: mazzo troppo piccolo (%d carte)" % [id, n])
		if not c.has("eroe"):
			guai.append("%s: manca l'eroe" % id)
	for id in cat["mappe"]:
		var m = cat["mappe"][id]
		for n in m["nodi"]:
			for v in m["nodi"][n].get("vicini", []):
				if not m["nodi"].has(v):
					guai.append("%s: il nodo %s è collegato a %s che non esiste" % [id, n, v])
				elif not (n in m["nodi"][v].get("vicini", [])):
					guai.append("%s: collegamento %s-%s a senso unico" % [id, n, v])
			if m["nodi"][n].get("zone", []).is_empty():
				guai.append("%s: il nodo %s non ha zona" % [id, n])
		for p in m.get("partenze", []):
			if not m["nodi"].has(p):
				guai.append("%s: partenza %s inesistente" % [id, p])
		if m.get("partenze", []).size() < 2:
			guai.append("%s: servono almeno due partenze" % id)
	return guai
