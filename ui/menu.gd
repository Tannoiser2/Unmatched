class_name Menu
extends Control
## Menu principale: lo stesso mondo del tavolo (velluto scuro, oro, pergamena) sopra l'arena in penombra.

signal vai(nome, dati)

const PRIMARIA := ["Partita rapida", "Un duello subito contro l'IA", "selezione", {"modo": "rapida"}]
const VOCI := [
	["Gioca contro IA", "Scegli avversari e difficoltà", "selezione", {"modo": "ia"}],
	["Multiplayer online", "Apri una stanza per gli amici", "stanza", {"modo": "online"}],
	["Modalità TV", "TV come tavolo, telefoni come plancia", "stanza", {"modo": "tv"}],
	["Partite salvate", "Riprendi un duello interrotto", "salvataggi", {}],
	["Tutorial", "Nove lezioni a turni guidati", "tutorial", {}],
	["Regolamento", "Tutte le regole, con ricerca", "regolamento", {}],
	["Combattenti", "Schede, mazzi e stile di gioco", "galleria", {"modo": "combattenti"}],
	["Espansioni", "Contenuti installati e importati", "galleria", {"modo": "espansioni"}],
	["Editor", "Crea combattenti, carte e arene", "editor", {}],
	["Impostazioni", "Suoni, velocità, nome", "impostazioni", {}],
]

var _radice: BoxContainer
var _sinistra: VBoxContainer
var _destra: VBoxContainer
var _griglia: GridContainer
var _emblema: Control
var _titolo: Label
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(FondaleMenu.new())
	var margine = MarginContainer.new()
	margine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lato in ["left", "right", "top", "bottom"]:
		margine.add_theme_constant_override("margin_" + lato, 44)
	add_child(margine)
	_radice = BoxContainer.new()
	_radice.add_theme_constant_override("separation", 40)
	margine.add_child(_radice)

	_sinistra = VBoxContainer.new()
	_sinistra.alignment = BoxContainer.ALIGNMENT_CENTER
	_sinistra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sinistra.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sinistra.add_theme_constant_override("separation", 6)
	_radice.add_child(_sinistra)
	_emblema = Control.new()
	_emblema.custom_minimum_size = Vector2(210, 210)
	_emblema.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_emblema.draw.connect(func(): Disegni.emblema_gioco(_emblema, _emblema.size / 2, min(_emblema.size.x, _emblema.size.y) / 2 - 6))
	_sinistra.add_child(_emblema)
	_titolo = Gioco.titolo("UNMATCHED", 96, Gioco.ORO)
	_titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titolo.add_theme_constant_override("outline_size", 12)
	_titolo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	_sinistra.add_child(_titolo)
	var filetto = Control.new()
	filetto.custom_minimum_size = Vector2(300, 22)
	filetto.draw.connect(func(): Disegni.filetto(filetto, filetto.size / 2, filetto.size.x * 0.8))
	_sinistra.add_child(filetto)
	var sotto = Gioco.etichetta("Duelli tattici fra combattenti che non si somigliano", 24, Gioco.PERGAMENA, 200)
	sotto.add_theme_font_override("font", Gioco.font_corsivo)
	sotto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Gioco.a_capo(sotto, 200)
	_sinistra.add_child(sotto)
	var conta = Gioco.etichetta("%d combattenti  ·  %d arene" % [Gioco.cat["combattenti"].size(), Gioco.cat["mappe"].size()], 18, Gioco.PERGAMENA_SCURA, 200)
	conta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sinistra.add_child(conta)

	var pannello = PanelContainer.new()
	pannello.add_theme_stylebox_override("panel", Gioco.riquadro(Color(Gioco.NOTTE, 0.86), Gioco.ORO_SCURO, 2, 12, 18))
	pannello.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pannello.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pannello.size_flags_stretch_ratio = 1.15
	_radice.add_child(pannello)
	_destra = VBoxContainer.new()
	_destra.add_theme_constant_override("separation", 12)
	pannello.add_child(_destra)
	_destra.add_child(_voce(PRIMARIA, true))
	_griglia = GridContainer.new()
	_griglia.columns = 2
	_griglia.add_theme_constant_override("h_separation", 12)
	_griglia.add_theme_constant_override("v_separation", 12)
	_destra.add_child(_griglia)
	for v in VOCI:
		_griglia.add_child(_voce(v, false))
	resized.connect(_disponi)
	_disponi()


func _voce(v: Array, primaria: bool) -> Button:
	var b = Button.new()
	b.custom_minimum_size = Vector2(150, 100 if primaria else 66)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	if primaria:
		b.add_theme_stylebox_override("normal", Gioco.riquadro(Gioco.ORO_SCURO, Gioco.ORO, 2, 10, 12))
		b.add_theme_stylebox_override("hover", Gioco.riquadro(Gioco.ORO_SCURO.lightened(0.18), Color("#f0d78a"), 2, 10, 12))
		b.add_theme_stylebox_override("pressed", Gioco.riquadro(Gioco.ORO, Color("#f0d78a"), 2, 10, 12))
	b.pressed.connect(func():
		Gioco.suona("tocco")
		vai.emit(v[2], v[3]))
	var box = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	b.add_child(box)
	var t = Gioco.titolo(v[0], 32 if primaria else 22, Gioco.INCHIOSTRO if primaria else Gioco.PERGAMENA)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.clip_text = true
	box.add_child(t)
	var d = Gioco.etichetta(v[1], 19 if primaria else 16, Color("#2a2030") if primaria else Gioco.PERGAMENA_SCURA, 60)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.clip_text = true
	box.add_child(d)
	return b


func _disponi() -> void:
	var stretto = size.x < size.y or size.x < 900
	_radice.vertical = stretto
	_sinistra.size_flags_stretch_ratio = 1.0
	var piccolo = size.y < 760
	_emblema.custom_minimum_size = Vector2(150, 150) if (stretto or piccolo) else Vector2(220, 220)
	var fs = 64 if stretto else clamp(int(size.x * 0.056), 60, 100)
	_titolo.add_theme_font_size_override("font_size", fs)
	_sinistra.size_flags_vertical = Control.SIZE_SHRINK_CENTER if stretto else Control.SIZE_EXPAND_FILL
	_destra.get_parent().size_flags_vertical = Control.SIZE_SHRINK_CENTER
