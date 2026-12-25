class_name Schermate
extends RefCounted
## Mattoni comuni alle schermate secondarie: cornice con titolo e pulsante Indietro.


static func cornice(su: Control, titolo: String, indietro: Callable) -> VBoxContainer:
	su.theme = Gioco.tema
	su.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sfondo = ColorRect.new()
	sfondo.color = Gioco.INCHIOSTRO
	sfondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	su.add_child(sfondo)
	var m = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for l in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + l, 16)
	su.add_child(m)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	var testa = HBoxContainer.new()
	testa.name = "Testa"
	testa.add_theme_constant_override("separation", 10)
	v.add_child(testa)
	testa.add_child(Gioco.pulsante("Indietro", indietro))
	var t = Gioco.titolo(titolo, 34)
	t.name = "Titolo"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	testa.add_child(t)
	return v


class Galleria_:
	pass
