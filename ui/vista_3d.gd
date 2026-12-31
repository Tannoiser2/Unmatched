class_name Vista3D
extends SubViewportContainer
## Il tavolo in 3D: il tabellone (disegnato in 2D da una MappaVista "solo tabellone") è steso su un piano,
## le pedine sono gettoni 3D fermi sul tavolo (mai rivolti verso la camera). Stesso stato e stessi eventi
## della MappaVista che lo contiene.

const LARG := 10.0   # la mappa è 1000 x 620 unità: 100 unità = 1 metro del tavolo virtuale
const ALT := 6.2
const FOV := 40.0

var mv: MappaVista
var _sv: SubViewport
var _pv: SubViewport
var _piano: MappaVista
var _cam: Camera3D
var _radice: Node3D
var _pedine := {}        # pid -> Node3D
var _anelli_nodi := {}   # nodo -> MeshInstance3D
var _tempo := 0.0
var yaw := 0.0
var pitch := 52.0        # gradi sopra l'orizzonte
var zoom := 1.0
var bersaglio := Vector3.ZERO
var _tocchi := {}
var _pizzico_dist := 0.0
var _pizzico_ang := 0.0
var _pizzico_y := 0.0
var _premuto := 0
var _trascinato := 0.0
var _sh_ritratto: Shader


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func costruisci(mappa_vista: MappaVista) -> void:
	mv = mappa_vista
	# 1) il tabellone in 2D, su una texture
	_pv = SubViewport.new()
	_pv.size = Vector2i(1400, 868)
	_pv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_pv.transparent_bg = false
	add_child(_pv)
	_piano = MappaVista.new()
	_piano.solo_tabellone = true
	_piano.interattiva = false
	_piano.size = Vector2(_pv.size)
	_pv.add_child(_piano)
	_piano.imposta(mv.m, mv.s)
	# 2) il mondo 3D
	_sv = SubViewport.new()
	_sv.own_world_3d = true
	_sv.msaa_3d = Viewport.MSAA_2X
	_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_sv)
	_radice = Node3D.new()
	_sv.add_child(_radice)
	var amb = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#15110d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.8, 0.78)   # luce morbida: niente bianchi bruciati
	env.ambient_light_energy = 0.9
	amb.environment = env
	_radice.add_child(amb)
	var sole = DirectionalLight3D.new()
	sole.light_energy = 0.35
	sole.light_color = Color(1.0, 0.96, 0.9)
	sole.rotation_degrees = Vector3(-55, 25, 0)
	sole.shadow_enabled = false
	_radice.add_child(sole)
	_cam = Camera3D.new()
	_cam.fov = FOV
	_cam.near = 0.1
	_cam.far = 100.0
	_radice.add_child(_cam)
	# tavolo di legno e tabellone
	var tav = MeshInstance3D.new()
	var pm0 = PlaneMesh.new()
	pm0.size = Vector2(60, 60)
	tav.mesh = pm0
	var mt0 = StandardMaterial3D.new()
	mt0.albedo_color = Color("#3a2a1c")
	mt0.roughness = 1.0
	tav.material_override = mt0
	tav.position.y = -0.03
	_radice.add_child(tav)
	var tab = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(LARG, ALT)
	tab.mesh = pm
	var mt = StandardMaterial3D.new()
	mt.albedo_texture = _pv.get_texture()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED   # i colori della mappa restano veri
	tab.material_override = mt
	_radice.add_child(tab)
	var bordo = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(LARG + 0.5, 0.08, ALT + 0.5)
	bordo.mesh = bm
	var mb = StandardMaterial3D.new()
	mb.albedo_color = Color("#241a10")
	mb.roughness = 1.0
	bordo.material_override = mb
	bordo.position.y = -0.045
	_radice.add_child(bordo)
	_sh_ritratto = Shader.new()
	_sh_ritratto.code = "shader_type spatial;\nrender_mode unshaded;\nuniform sampler2D tex : source_color;\nvoid fragment() {\n\tvec2 d = UV - vec2(0.5);\n\tif (length(d) > 0.5) { discard; }\n\tALBEDO = texture(tex, UV).rgb * 0.92;\n}\n"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("yaw3d="):
			yaw = float(a.get_slice("=", 1))
		elif a.begins_with("pitch3d="):
			pitch = float(a.get_slice("=", 1))
	resized.connect(_adatta)
	_adatta()
	_aggiorna_camera()


func _adatta() -> void:
	_aggiorna_camera()


func _dist_base() -> float:
	var asp = max(size.x, 1.0) / max(size.y, 1.0)
	var t = tan(deg_to_rad(FOV) / 2.0)
	var d_alt = (ALT / 2.0 + 0.3) / t
	var d_larg = (LARG / 2.0 + 0.3) / (t * asp)
	return max(d_alt, d_larg) * 1.02


func _aggiorna_camera() -> void:
	if _cam == null:
		return
	var d = _dist_base() / zoom
	var py = deg_to_rad(pitch)
	var dir = Vector3(sin(deg_to_rad(yaw)) * cos(py), sin(py), cos(deg_to_rad(yaw)) * cos(py))
	_cam.position = bersaglio + dir * d
	_cam.look_at(bersaglio, Vector3.UP)


func _limita() -> void:
	bersaglio.x = clamp(bersaglio.x, -LARG / 2.0, LARG / 2.0)
	bersaglio.z = clamp(bersaglio.z, -ALT / 2.0, ALT / 2.0)
	pitch = clamp(pitch, 22.0, 89.0)
	zoom = clamp(zoom, 0.6, 4.0)


## coordinate mappa (1000 x 620) -> mondo 3D
static func a_mondo(p: Vector2) -> Vector3:
	return Vector3((p.x - 500.0) / 100.0, 0.0, (p.y - 310.0) / 100.0)


func _pos_mondo_pedina(pid: int) -> Vector3:
	return a_mondo(mv.mostra_nodo[pid])


# ───────────────────────── pedine ─────────────────────────

func _crea_pedina(pid: int) -> Node3D:
	var p = mv.s["pedine"][pid]
	var def = mv.m.def_comb(mv.s, int(p["g"]))
	var eroe = p["tipo"] == "eroe"
	var r = 0.34 if eroe else 0.25
	var sq: Color = Gioco.COLORI_SQUADRA[int(mv.s["giocatori"][int(p["g"])]["squadra"]) % 4]
	var n = Node3D.new()
	# ombra a macchia
	var om = MeshInstance3D.new()
	var cm0 = CylinderMesh.new()
	cm0.top_radius = r * 1.25
	cm0.bottom_radius = r * 1.25
	cm0.height = 0.004
	om.mesh = cm0
	var mo = StandardMaterial3D.new()
	mo.albedo_color = Color(0, 0, 0, 0.45)
	mo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	om.material_override = mo
	om.position.y = 0.012
	n.add_child(om)
	# eroe con miniatura vera (dai moduli TTS) oppure gettone con il ritratto
	var mod: Node3D = null
	if eroe:
		mod = _modello_eroe(str(mv.s["giocatori"][int(p["g"])]["comb"]), sq)
	if mod != null:
		n.add_child(mod)
	else:
		_gettone(n, def, eroe, r, sq)
	# punti vita: etichetta piatta sul davanti della base
	var et = Label3D.new()
	et.name = "pv"
	et.font = Gioco.font_titoli
	et.font_size = 96
	et.pixel_size = 0.0028
	et.outline_size = 24
	et.modulate = Color("#fff3d6")
	et.outline_modulate = Color("#601010")
	et.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	et.position = Vector3(0, 0.1, r * 1.25)
	et.rotation_degrees.x = -50.0
	et.no_depth_test = false
	n.add_child(et)
	# anello di selezione
	var an = MeshInstance3D.new()
	an.name = "anello"
	var tm = TorusMesh.new()
	tm.inner_radius = r * 1.3
	tm.outer_radius = r * 1.5
	an.mesh = tm
	var man = StandardMaterial3D.new()
	man.albedo_color = Color(1, 0.95, 0.7)
	man.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	an.material_override = man
	an.position.y = 0.03
	an.visible = false
	n.add_child(an)
	_radice.add_child(n)
	return n


static var _mappa_modelli: Dictionary = {}
static var _mappa_letta := false

## Miniatura 3D dell'eroe (ricavata dai moduli TTS), ferma sul tavolo e rivolta verso il basso della mappa.
## Le sculture senza texture sono resine opache col colore della squadra. Null se il combattente non ha modello.
func _modello_eroe(cid: String, sq: Color) -> Node3D:
	if not _mappa_letta:
		_mappa_letta = true
		var f = FileAccess.get_file_as_string("res://contenuti/unmatchedtts/modelli3d/mappa.json")
		var j = JSON.parse_string(f)
		if j is Dictionary:
			_mappa_modelli = j
	if not _mappa_modelli.has(cid):
		return null
	var ps = load("res://contenuti/unmatchedtts/modelli3d/%s.glb" % str(_mappa_modelli[cid]))
	if ps == null:
		return null
	var m: Node3D = ps.instantiate()
	var box := AABB()
	var primo := true
	var mesh_i: Array = m.find_children("*", "MeshInstance3D", true, false)
	for mi in mesh_i:
		var b: AABB = mi.get_aabb()
		box = b if primo else box.merge(b)
		primo = false
	if primo or box.size.y <= 0.0:
		return null
	# scala: impronta sulla casella di circa 0,8 m, altezza al massimo 1,35 m
	var imp = maxf(box.size.x, box.size.z)
	var k = minf(0.8 / imp, 1.35 / box.size.y)
	m.scale = Vector3.ONE * k
	var c = box.get_center()
	m.position = Vector3(-c.x * k, 0.02 - box.position.y * k, -c.z * k)
	for mi in mesh_i:
		var mat = mi.get_active_material(0)
		if mat is BaseMaterial3D and mat.albedo_texture == null:
			var m2: BaseMaterial3D = mat.duplicate()
			m2.albedo_color = Color(0.86, 0.83, 0.76).lerp(sq, 0.28)
			m2.roughness = 0.8
			mi.material_override = m2
	var nodo = Node3D.new()
	nodo.add_child(m)
	return nodo

## Gettone piatto in piedi con il ritratto: per i combattenti senza miniatura 3D.
func _gettone(n: Node3D, def: Dictionary, eroe: bool, r: float, sq: Color) -> void:
	# base
	var base = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = r * 1.05
	cm.bottom_radius = r * 1.12
	cm.height = 0.07
	base.mesh = cm
	var mbase = StandardMaterial3D.new()
	mbase.albedo_color = sq
	mbase.roughness = 0.9
	base.material_override = mbase
	base.position.y = 0.04
	n.add_child(base)
	# gettone in piedi, fermo sul tavolo
	var alt = r * (3.1 if eroe else 2.5)
	var gett = Node3D.new()
	gett.position.y = 0.075 + alt / 2.0
	n.add_child(gett)
	var bordo = MeshInstance3D.new()
	var cm2 = CylinderMesh.new()
	cm2.top_radius = alt / 2.0
	cm2.bottom_radius = alt / 2.0
	cm2.height = 0.07
	bordo.mesh = cm2
	bordo.rotation_degrees.x = 90.0
	var mbordo = StandardMaterial3D.new()
	mbordo.albedo_color = sq.darkened(0.15)
	mbordo.roughness = 0.9
	bordo.material_override = mbordo
	gett.add_child(bordo)
	var tx = Gioco.immagine(def, "ritratto" if eroe else "ritratto_gregario")
	for lato in [1.0, -1.0]:
		var q = MeshInstance3D.new()
		var qm = QuadMesh.new()
		qm.size = Vector2(alt * 0.94, alt * 0.94)
		q.mesh = qm
		var mq: Material
		if tx != null:
			var sm = ShaderMaterial.new()
			sm.shader = _sh_ritratto
			sm.set_shader_parameter("tex", tx)
			mq = sm
		else:
			var sm2 = ShaderMaterial.new()
			sm2.shader = _sh_ritratto
			sm2.set_shader_parameter("tex", _medaglione(Color(str(def.get("colore", "#556677")))))
			mq = sm2
		q.material_override = mq
		q.position.z = 0.0365 * lato
		if lato < 0:
			q.rotation_degrees.y = 180.0
		gett.add_child(q)


## Immagine di ripiego quando la pedina non ha ritratto: disco colorato con un bordo chiaro e uno scuro.
func _medaglione(col: Color) -> Texture2D:
	var img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var d = Vector2(x - 63.5, y - 63.5).length() / 64.0
			var c = col
			if d > 0.86:
				c = col.lightened(0.45)
			elif d > 0.74:
				c = col.darkened(0.35)
			elif d < 0.3:
				c = col.lightened(0.2)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _anello_nodo(nodo: String) -> MeshInstance3D:
	if _anelli_nodi.has(nodo):
		return _anelli_nodi[nodo]
	var an = MeshInstance3D.new()
	var tm = TorusMesh.new()
	tm.inner_radius = 0.3
	tm.outer_radius = 0.37
	an.mesh = tm
	var man = StandardMaterial3D.new()
	man.albedo_color = Color(Gioco.ORO)
	man.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	an.material_override = man
	var d = mv.m.mappa(mv.s)["nodi"][nodo]
	an.position = a_mondo(Vector2(float(d["x"]), float(d["y"]))) + Vector3(0, 0.02, 0)
	an.visible = false
	_radice.add_child(an)
	_anelli_nodi[nodo] = an
	return an


func _process(dt: float) -> void:
	if mv == null or mv.s.is_empty():
		return
	_tempo += dt
	# il piano 2D vede lo stesso stato della mappa
	_piano.m = mv.m
	_piano.s = mv.s
	_piano.nodi_attivi = mv.nodi_attivi
	_piano.lampi = mv.lampi
	_piano.mostra_nodo = mv.mostra_nodo
	_piano.mostra_pv = mv.mostra_pv
	_piano.nascoste = mv.nascoste
	_piano.queue_redraw()
	var pul = 0.5 + 0.5 * sin(_tempo * 5.0)
	for pid in mv.mostra_nodo:
		var p = mv.s["pedine"][pid]
		if not _pedine.has(pid):
			_pedine[pid] = _crea_pedina(pid)
		var n: Node3D = _pedine[pid]
		n.visible = not mv.nascoste.has(pid)
		if not n.visible:
			continue
		var pos = _pos_mondo_pedina(pid)
		if mv.scossa.has(pid):
			pos += Vector3(sin(_tempo * 70.0), 0, cos(_tempo * 55.0)) * 0.05 * float(mv.scossa[pid])
		n.position = pos
		var et: Label3D = n.get_node("pv")
		et.text = str(int(mv.mostra_pv.get(pid, p["pv"])))
		var an: MeshInstance3D = n.get_node("anello")
		an.visible = mv.pedine_attive.has(pid) or mv.pedina_sel == pid
		an.scale = Vector3.ONE * (1.0 + 0.08 * pul)
	var nodi = mv.m.mappa(mv.s)["nodi"]
	for nd in nodi:
		var a = _anello_nodo(nd)
		a.visible = mv.nodi_attivi.has(nd)
		if a.visible:
			a.scale = Vector3.ONE * (1.0 + 0.1 * pul)
	_aggiorna_camera()


# ───────────────────────── comandi ─────────────────────────

func entrata(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_tocchi[ev.index] = ev.position
		else:
			_tocchi.erase(ev.index)
		_pizzico_dist = 0.0
		_pizzico_ang = 0.0
		_pizzico_y = 0.0
		if ev.pressed:
			_trascinato = 0.0
		elif _tocchi.is_empty() and _trascinato < 10.0:
			_clic(ev.position)
		return
	if ev is InputEventScreenDrag:
		var prec: Vector2 = _tocchi.get(ev.index, ev.position)
		_tocchi[ev.index] = ev.position
		if _tocchi.size() >= 2:
			var k = _tocchi.keys()
			var a: Vector2 = _tocchi[k[0]]
			var b: Vector2 = _tocchi[k[1]]
			var d = a.distance_to(b)
			var ang = (b - a).angle()
			var cy = (a.y + b.y) / 2.0
			if _pizzico_dist > 0.0 and d > 0.0:
				zoom *= d / _pizzico_dist
				# la mappa gira seguendo il verso delle dita
				var da = wrapf(ang - _pizzico_ang, -PI, PI)
				yaw += rad_to_deg(da)
				# le due dita che salgono o scendono inclinano la mappa
				pitch += (cy - _pizzico_y) * 0.18
				_limita()
			_pizzico_dist = d
			_pizzico_ang = ang
			_pizzico_y = cy
			_trascinato = 99.0
		elif _tocchi.size() == 1:
			_trascinato += ev.relative.length()
			if _trascinato >= 10.0:
				_sposta(ev.position - prec)
		return
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			zoom *= 1.12
			_limita()
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			zoom /= 1.12
			_limita()
		elif ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if ev.pressed:
				_premuto = ev.button_index
				_trascinato = 0.0
			else:
				if _premuto == MOUSE_BUTTON_LEFT and _trascinato < 10.0 and _tocchi.size() < 2:
					_clic(ev.position)
				_premuto = 0
	elif ev is InputEventMouseMotion and _premuto != 0 and _tocchi.size() < 2:
		_trascinato += ev.relative.length()
		if _premuto == MOUSE_BUTTON_LEFT:
			if _trascinato >= 10.0:
				_sposta(ev.relative)
		else:
			yaw -= ev.relative.x * 0.4
			pitch += ev.relative.y * 0.3
			_limita()


func _sposta(rel: Vector2) -> void:
	var k = (2.0 * tan(deg_to_rad(FOV) / 2.0) * _dist_base() / zoom) / max(size.y, 1.0)
	var y = deg_to_rad(yaw)
	var destra = Vector3(cos(y), 0, -sin(y))
	var avanti = Vector3(-sin(y), 0, -cos(y))
	bersaglio -= destra * rel.x * k
	bersaglio += avanti * rel.y * k / max(sin(deg_to_rad(pitch)), 0.3)
	_limita()


## punto del tavolo sotto il dito (coordinate mappa), oppure (-9999, -9999)
func _punto_mappa(pos: Vector2) -> Vector2:
	var o = _cam.project_ray_origin(pos)
	var d = _cam.project_ray_normal(pos)
	if abs(d.y) < 0.0001:
		return Vector2(-9999, -9999)
	var t = -o.y / d.y
	if t < 0:
		return Vector2(-9999, -9999)
	var q = o + d * t
	return Vector2(q.x * 100.0 + 500.0, q.z * 100.0 + 310.0)


func _clic(pos: Vector2) -> void:
	if not mv.interattiva or mv.s.is_empty():
		return
	var q = _punto_mappa(pos)
	if q.x < -9000:
		return
	var meglio = -1
	var dm = 34.0 * 1.25
	for pid in mv.mostra_nodo:
		if mv.nascoste.has(pid):
			continue
		var d = mv.mostra_nodo[pid].distance_to(q)
		if d < dm:
			dm = d
			meglio = pid
	if meglio >= 0 and mv.pedine_attive.has(meglio):
		mv.pedina_scelta.emit(meglio)
		return
	for n in mv.m.mappa(mv.s)["nodi"]:
		if mv.nodi_attivi.has(n) and mv._pos_nodo(n).distance_to(q) < 34.0 * 1.3:
			mv.nodo_scelto.emit(n)
			return
	if meglio >= 0:
		mv.pedina_scelta.emit(meglio)
