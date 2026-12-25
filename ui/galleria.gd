class_name Galleria
extends Control
## Combattenti (scheda completa, uno alla volta) ed Espansioni installate.

signal vai(nome, dati)

var modo := "combattenti"
var indice := 0
var scheda: Control
var corpo: VBoxContainer


func _ready() -> void:
	corpo = Schermate.cornice(self, "Combattenti" if modo == "combattenti" else "Espansioni", func(): vai.emit("menu", {}))
	if modo == "combattenti":
		var testa = corpo.get_node("Testa")
		testa.add_child(Gioco.pulsante("Precedente", func(): _cambia(-1)))
		testa.add_child(Gioco.pulsante("Successivo", func(): _cambia(1)))
		var p = PanelContainer.new()
		p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		corpo.add_child(p)
		scheda = Control.new()
		scheda.clip_contents = true
		scheda.draw.connect(func():
			var ids = Gioco.cat["combattenti"].keys()
			Selezione.disegna_scheda(scheda, Gioco.cat["combattenti"][ids[indice % ids.size()]]))
		p.add_child(scheda)
	else:
		_espansioni()


func _cambia(d: int) -> void:
	var n = Gioco.cat["combattenti"].size()
	indice = (indice + d + n) % n
	scheda.queue_redraw()


func _espansioni() -> void:
	var g = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_child(g)
	var lista = Gioco.cat["espansioni"].values()
	for e in lista.slice(0, 6):
		var p = PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		g.add_child(p)
		var v = VBoxContainer.new()
		p.add_child(v)
		v.add_child(Gioco.titolo(str(e["nome"]), 24))
		var dove = "Distribuita col gioco"
		if str(e["cartella"]).begins_with("user://importati"):
			dove = "Importata su questo dispositivo: non viene pubblicata"
		elif str(e["cartella"]).begins_with("user://editor"):
			dove = "Creata con l'editor"
		v.add_child(Gioco.etichetta(dove, 18, Gioco.ORO, 300))
		v.add_child(Gioco.a_capo(Gioco.etichetta(str(e["descrizione"]), 20, Gioco.PERGAMENA), 300))
		v.add_child(Gioco.etichetta("%d combattenti · %d carte · %d arene" % [e["combattenti"].size(), e["carte"].size(), e["mappe"].size()], 20, Gioco.PERGAMENA_SCURA, 300))
	var nota = Gioco.a_capo(Gioco.etichetta("Per aggiungere contenuti: crea un'espansione con l'Editor, oppure importa in locale un modulo con lo strumento strumenti/importa_tts.py (vedi documenti/IMPORTAZIONE.md). Le espansioni importate restano su questo dispositivo.", 19, Gioco.PERGAMENA_SCURA), 600)
	corpo.add_child(nota)
	if lista.size() > 6:
		corpo.add_child(Gioco.etichetta("Altre %d espansioni installate: si vedono nell'Editor." % (lista.size() - 6), 18, Gioco.PERGAMENA_SCURA, 400))
