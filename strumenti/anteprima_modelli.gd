extends SceneTree
# Contact sheet dei modelli 3D importati: godot --path . -s strumenti/anteprima_modelli.gd -- foto=/tmp/ft/m.png
func _initialize() -> void:
	var foto = "/tmp/ft/modelli.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("foto="): foto = a.substr(5)
	var mappa = JSON.parse_string(FileAccess.get_file_as_string("res://contenuti/unmatchedtts/modelli3d/mappa.json"))
	var nomi = mappa.values()
	var vp = SubViewport.new()
	vp.size = Vector2i(1800, 1000)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 15.0
	vp.add_child(cam)
	var luce = DirectionalLight3D.new()
	luce.rotation_degrees = Vector3(-40, -30, 0)
	luce.light_energy = 0.9
	vp.add_child(luce)
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.25, 0.27, 0.3)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.8)
	env.ambient_light_energy = 0.8
	var we = WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var i = 0
	for n in nomi:
		var ps = load("res://contenuti/unmatchedtts/modelli3d/%s.glb" % n)
		if ps == null:
			print("MANCA ", n); continue
		var m = ps.instantiate()
		var box = AABB()
		var primo = true
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var b = mi.get_aabb()
			if primo: box = b; primo = false
			else: box = box.merge(b)
		var s = 1.9 / box.size.y
		m.scale = Vector3.ONE * s
		var c = box.get_center()
		m.position = Vector3((i % 9) * 1.3 - 0.0, 3.2 * (1 - (i / 9)) * 0.0 - (i / 9) * 2.6 + 6.0, 0) - Vector3(c.x * s, box.position.y * s, c.z * s)
		vp.add_child(m)
		print(n, " h=", snappedf(box.size.y, 0.01), " ", box.size)
		i += 1
	cam.size = 14.0
	cam.look_at_from_position(Vector3(5.2, 3.0, 14), Vector3(5.2, 3.0, 0))
	for k in 6: await process_frame
	vp.get_texture().get_image().save_png(foto)
	quit()
