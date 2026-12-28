extends SceneTree
## Macht kleine Bilder aus den echten Modellen, für Laden, Skilltree und Bauleiste.
## Start: godot --path . -s tools/make_icons.gd

const SIZE := 224


func _init() -> void:
	var ids: Array = ["refill"]
	for list: Array in [Balance.TECH, Balance.UPGRADES]:
		for t: Dictionary in list:
			ids.append(t.id)
	for id: String in Balance.BUILD_ORDER:
		if not ids.has(id):
			ids.append(id)
	var only := OS.get_cmdline_user_args()
	make(ids if only.is_empty() else Array(only))


func make(ids: Array) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await process_frame
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b8b4ff")
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for l: Array in [[Vector3(-0.7, -0.9, -0.6), Color("#fff1dd"), 1.15], [Vector3(0.9, 0.1, 0.3), Color("#9a6bff"), 1.1]]:
		var sun := DirectionalLight3D.new()
		sun.light_color = l[1]
		sun.light_energy = l[2]
		vp.add_child(sun)
		sun.look_at_from_position(Vector3.ZERO, l[0])
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	for id: String in ids:
		var parts := FactoryModels.icon(id)
		var hold := Node3D.new()
		vp.add_child(hold)
		var a := MeshInstance3D.new()
		a.mesh = parts[0]
		hold.add_child(a)
		var box := a.mesh.get_aabb() if a.mesh != null else AABB(Vector3.ZERO, Vector3.ONE)
		if parts.size() > 2:
			var b := MeshInstance3D.new()
			b.mesh = parts[1]
			b.position = parts[2]
			if id == "mixer":
				b.rotation.x = 0.95
			hold.add_child(b)
			box = box.merge(AABB(b.mesh.get_aabb().position + b.position, b.mesh.get_aabb().size))
		if box.position.y < -0.3 and id in Balance.BUILD:      # Sockel unter der Erde nicht mitzählen
			box = AABB(Vector3(box.position.x, 0.0, box.position.z), Vector3(box.size.x, box.end.y, box.size.z))
		if id in ["spade", "power", "spoon", "hammer", "speed", "cracker", "refill"]:
			hold.rotation = Vector3(0.0, 0.3, -0.75)
		var mid := hold.basis * box.get_center()
		var r := box.size.length() * 0.5
		cam.size = r * (1.72 if id in ["spade", "power", "hammer", "speed", "cracker", "refill", "spoon"] else 1.62)
		cam.look_at_from_position(mid + Vector3(0.75, 0.62, 1.0).normalized() * (r + 6.0), mid)
		for i in 2:
			await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("res://icons/%s.png" % id)
		hold.queue_free()
	vp.queue_free()
	quit()
