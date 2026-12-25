class_name Editor
extends Control
signal vai(nome, dati)
func _ready() -> void:
	Schermate.cornice(self, "Editor", func(): vai.emit("menu", {}))
