class_name Salvataggi
extends Control
## Partite salvate: l'ultima in automatico e quelle delle stanze, da riprendere o cancellare.

signal vai(nome, dati)

var corpo: VBoxContainer
var lista: VBoxContainer
var pagina := 0


func _ready() -> void:
	corpo = Schermate.cornice(self, "Partite salvate", func(): vai.emit("menu", {}))
	lista = VBoxContainer.new()
	lista.add_theme_constant_override("separation", 8)
	lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_child(lista)
	_rifai()


func _rifai() -> void:
	for c in lista.get_children():
		c.queue_free()
	var tutti = Gioco.elenco_salvataggi()
	if tutti.is_empty():
		lista.add_child(Gioco.etichetta("Nessuna partita salvata. Ogni duello si salva da solo a ogni mossa: se esci, lo ritrovi qui.", 22, Gioco.PERGAMENA_SCURA, 600))
		return
	var per_pagina = 7
	for sv in tutti.slice(pagina * per_pagina, (pagina + 1) * per_pagina):
		var riga = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 10)
		lista.add_child(riga)
		var st = sv["stato"]
		var e = Gioco.etichetta("%s  ·  turno %d  ·  %s" % [sv.get("titolo", sv["file"]), int(st["turno"]["n"]), str(sv.get("quando", "")).replace("T", " ")], 21, Gioco.PERGAMENA, 500)
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		e.clip_text = true
		riga.add_child(e)
		riga.add_child(Gioco.pulsante("Riprendi", func():
			if str(sv.get("stanza", "")) != "":
				vai.emit("stanza", {"modo": "online", "ripresa": {"cfg": sv["cfg"], "stato": st, "codice": sv["stanza"]}})
			else:
				vai.emit("tavolo", {"cfg": sv["cfg"], "stato": st, "extra": {"salva": sv["file"]}})))
		riga.add_child(Gioco.pulsante("Cancella", func():
			Gioco.cancella_salvataggio(sv["file"])
			_rifai()))
	if tutti.size() > per_pagina:
		lista.add_child(Gioco.pulsante("Altre partite", func():
			pagina = (pagina + 1) % int(ceil(float(tutti.size()) / per_pagina))
			_rifai()))
