extends SceneTree
# Ritratti dai modelli 3D: godot --path . -s strumenti/ritratti_3d.gd -- uscita=/tmp/rit
func _initialize() -> void:
	var uscita = "/tmp/rit"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("uscita="): uscita = a.substr(7)
	var mappa = JSON.parse_string(FileAccess.get_file_as_string("res://contenuti/unmatchedtts/modelli3d/mappa.json"))
	var vp = SubViewport.new()
	vp.size = Vector2i(320, 320)
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	var luce = DirectionalLight3D.new()
	luce.rotation_degrees = Vector3(-30, -20, 0)
	luce.light_energy = 0.45
	vp.add_child(luce)
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.15, 0.17)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.ambient_light_energy = 0.5
	var we = WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for id in mappa:
		var ps = load("res://contenuti/unmatchedtts/modelli3d/%s.glb" % mappa[id])
		if ps == null:
			continue
		var m = ps.instantiate()
		if id.replace("unmatchedt_", "") in ["pandora", "loki", "blackbeard", "chupacabra"]:
			m.rotation_degrees.y = 180.0  # modelli importati rivolti all'indietro
		vp.add_child(m)
		var box = AABB()
		var primo = true
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var b = mi.global_transform * mi.get_aabb()
			box = b if primo else box.merge(b)
			primo = false
		var alt = box.size.y
		var lato = max(alt * 0.5, box.size.x * 0.75)
		var cima = box.position.y + alt
		var c = Vector3(box.get_center().x, cima - lato * 0.5 + alt * 0.0, box.get_center().z)
		cam.size = lato
		cam.look_at_from_position(c + Vector3(0, 0, 20), c)
		await process_frame
		await process_frame
		await process_frame
		vp.get_texture().get_image().save_png("%s/%s.png" % [uscita, id])
		m.queue_free()
		await process_frame
	quit()
