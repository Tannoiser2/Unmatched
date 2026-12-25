class_name Impostazioni
extends Control

signal vai(nome, dati)


func _ready() -> void:
	var corpo = Schermate.cornice(self, "Impostazioni", func():
		Gioco.salva_impostazioni()
		vai.emit("menu", {}))
	var g = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 18)
	corpo.add_child(g)
	g.add_child(Gioco.etichetta("Il tuo nome", 24, Gioco.PERGAMENA, 260))
	var nome = LineEdit.new()
	nome.text = str(Gioco.imp["nome"])
	nome.max_length = 20
	nome.custom_minimum_size = Vector2(360, 46)
	nome.text_changed.connect(func(t): Gioco.imp["nome"] = t if t.strip_edges() != "" else "Giocatore")
	g.add_child(nome)
	g.add_child(Gioco.etichetta("Volume dei suoni", 24, Gioco.PERGAMENA, 260))
	g.add_child(_scelta(["Spento", "Basso", "Medio", "Alto"], [0.0, 0.35, 0.7, 1.0], "volume"))
	g.add_child(Gioco.etichetta("Velocità delle animazioni", 24, Gioco.PERGAMENA, 260))
	g.add_child(_scelta(["Lenta", "Normale", "Veloce", "Fulminea"], [0.6, 1.0, 1.8, 4.0], "velocita"))
	g.add_child(Gioco.etichetta("Schermo intero", 24, Gioco.PERGAMENA, 260))
	g.add_child(Gioco.pulsante("Cambia", func():
		var w = get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN))
	var nota = Gioco.a_capo(Gioco.etichetta("Sul tavolo: trascina per spostare l'arena, rotella o due dita per ingrandire. Le carte in mano sono i comandi: tocca una carta e poi, se serve, il bersaglio.", 21, Gioco.PERGAMENA_SCURA), 600)
	corpo.add_child(nota)


func _scelta(nomi: Array, valori: Array, chiave: String) -> HBoxContainer:
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var gruppo = ButtonGroup.new()
	for i in nomi.size():
		var b = Button.new()
		b.text = nomi[i]
		b.toggle_mode = true
		b.button_group = gruppo
		b.custom_minimum_size = Vector2(130, 46)
		b.button_pressed = is_equal_approx(float(Gioco.imp[chiave]), float(valori[i]))
		b.pressed.connect(func():
			Gioco.imp[chiave] = valori[i]
			Gioco.suona("tocco"))
		hb.add_child(b)
	return hb
