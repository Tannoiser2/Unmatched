extends SceneTree
# Prova il tocco sulla mappa: un dito sposta, due dita zoomano e spostano, staccando non salta.
var fatte := 0
var fallite := 0

func controlla(n: String, v: bool) -> void:
	fatte += 1
	if not v:
		fallite += 1
		print("FALLITA: ", n)

func tocco(v, i: int, pos: Vector2, giu: bool) -> void:
	var e = InputEventScreenTouch.new()
	e.index = i
	e.position = pos
	e.pressed = giu
	v._gui_input(e)

func trascina(v, i: int, pos: Vector2) -> void:
	var e = InputEventScreenDrag.new()
	e.index = i
	e.position = pos
	v._gui_input(e)

func _initialize() -> void:
	await process_frame
	var v = load("res://ui/mappa_vista.gd").new()
	v.size = Vector2(1000, 620)
	var z0 = v.zoom
	# pizzico: dita che si allontanano -> zoom aumenta
	tocco(v, 0, Vector2(400, 300), true)
	tocco(v, 1, Vector2(600, 300), true)
	trascina(v, 0, Vector2(400, 300))
	trascina(v, 1, Vector2(600, 300))
	trascina(v, 0, Vector2(350, 300))
	trascina(v, 1, Vector2(650, 300))
	controlla("pizzico in fuori ingrandisce", v.zoom > z0)
	# due dita che traslano insieme -> la mappa segue
	var sp0 = v.spostamento
	trascina(v, 0, Vector2(350, 350))
	trascina(v, 1, Vector2(650, 350))
	controlla("due dita trascinano la mappa", v.spostamento.y > sp0.y)
	# staccando un dito la mappa non salta
	var sp1 = v.spostamento
	var z1 = v.zoom
	tocco(v, 1, Vector2(650, 350), false)
	controlla("staccando un dito non salta", v.spostamento == sp1 and v.zoom == z1)
	tocco(v, 0, Vector2(350, 350), false)
	print("== prove del tocco: %d fatte, %d fallite ==" % [fatte, fallite])
	quit(1 if fallite > 0 else 0)
