class_name Main
extends Node3D
## Verbindet Regeln, Welt, Figur und Anzeige.

const SETTINGS := "user://einstellungen.cfg"
var state: GameState
var world: World
var player: Player
var hud := Hud.new()
var audio := Audio.new()
var space_cam := Camera3D.new()
var title_cam := Camera3D.new()
var title_thief: MeshInstance3D
var mode := "title"                    # title, play, space
var settings := {"vol": 0.8, "music": 0.6, "mouse": 1.0, "fov": 72.0, "full": true, "lang": "", "quality": 2}
var spot := {}
var back_to := ""
var testing := false                   # Testlauf: keine Datei, kein Vollbild
var bot: Bot
var stress := {}
# Baumodus
var build_on := false
var build_at := 0
var build_turn := 0
var example := false                   # Beispiel-Fabrik, eigener Spielstand
var _drag := -1                        # letztes Feld beim Ziehen
var _removing := false
var _ghost := MeshInstance3D.new()
var _ghost_id := ""
var _pointer := MeshInstance3D.new()   # großer Pfeil: da kommen die Kisten heraus
var _slow := 0.0

var _save_t := 0.0
var _hold := false
var _winch_t := 0.0
var _crank_t := 0.0
var _space_t := 0.0
var _busy := false
var _end_in := -1.0
var _fps_sum := 0.0
var _fps_n := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot") or a.begins_with("--shot") or a.begins_with("--bild") or a in ["--tempo", "--faelle", "--fabrik"]:
			testing = true
			SaveGame.suffix = "_test"
	get_tree().auto_accept_quit = false
	_load_settings()
	add_child(audio)
	add_child(hud)
	hud.action.connect(_on_action)
	for c: Camera3D in [space_cam, title_cam]:
		c.far = 1500.0
		add_child(c)
	_new_world(SaveGame.read())
	_apply_settings()
	show_title()
	if testing and OS.get_cmdline_user_args()[0].begins_with("--bild"):
		var studio: Node = load("res://tools/studio.gd").new()
		studio.main = self
		add_child(studio)
	elif testing:
		bot = Bot.new()
		bot.main = self
		add_child(bot)


# ---------- Aufbau ----------

func _new_world(save: Dictionary) -> void:
	stop_stress()
	if world != null and player != null:
		set_build(false)
	build_on = false
	if world != null:
		world.queue_free()
		player.queue_free()
		title_thief.queue_free()
	state = GameState.new()
	state.event.connect(_on_event)
	if not save.is_empty():
		state.from_dict(save)
	_end_in = 4.0 if (state.house_gone and not state.ended) or (state.has_part("dome") and not state.ended2) else -1.0
	if _ghost.get_parent() != null:
		_ghost.get_parent().remove_child(_ghost)
		_pointer.get_parent().remove_child(_pointer)
	world = World.new()
	add_child(world)
	world.setup(state, hud.f7)
	world.add_child(_ghost)
	if _pointer.get_parent() == null:
		_pointer.mesh = FactoryModels.pointer()
		_pointer.material_override = MeshBuilder.material()
		_pointer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ghost.get_parent().add_child(_pointer)
	_pointer.visible = false
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.visible = false
	set_quality(settings.quality)
	world.collected.connect(func(m: String) -> void: audio.play("step", 0.35))
	world.pocketed.connect(func(m: float) -> void:
		audio.play("pick")
		hud.pulse_money())
	world.boom.connect(_on_boom)
	player = Player.new()
	add_child(player)
	player.setup(state, world)
	player.hit.connect(_on_hit)
	player.step_taken.connect(func() -> void: audio.play("step", 0.4))
	player.landed.connect(func() -> void: audio.play("dig_l", 0.6))
	var d := PlanetGrid.START
	if save.has("player"):
		d = Vector3(save.player[0], save.player[1], save.player[2])
	player.teleport(d, state.hq_dir - d if save.has("player") else Vector3.UP)
	title_thief = Models.thief()
	title_thief.scale = Vector3.ONE * 0.8
	add_child(title_thief)
	player.cam.fov = settings.fov
	player.mouse_speed = settings.mouse


func show_title() -> void:
	if mode == "space":
		_leave_space()
	mode = "title"
	# vor der Zentrale: dort wird nie gegraben, der Dieb steht also immer auf Gras
	var hb := Geo.stand(state.hq_dir, state.hq_yaw)
	var at := func(x: float, z: float) -> Vector3: return (state.hq_dir * Balance.RADIUS + hb.x * x + hb.z * z).normalized()
	var d: Vector3 = at.call(0.2, 4.0)
	var front := hb.z + hb.x * -0.1
	title_thief.visible = true
	title_thief.transform = Transform3D(Geo.stand(d, front).scaled(Vector3.ONE * 0.8), state.grid.surface(d))
	player.active = false
	player.visible = false
	var c: Vector3 = at.call(-1.6, 9.0)
	var ground := Balance.RADIUS + state.grid.elev[PlanetGrid.cell_at(c)]
	title_cam.fov = 58.0
	title_cam.look_at_from_position(c * (ground + 1.8), at.call(-1.7, 0.0) * (ground + 2.9), c)
	title_cam.current = true
	hud.play.visible = false
	hud.open_title(SaveGame.exists())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func start_play() -> void:
	mode = "play"
	hud.close()
	hud.play.visible = true
	title_thief.visible = false
	player.visible = true
	player.cam.current = true
	audio.start()
	resume()


func resume() -> void:
	hud.close()
	player.active = mode == "play" and stress.is_empty()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mode == "play" and not testing else Input.MOUSE_MODE_VISIBLE


func open_window(id: String, tab := "buy") -> void:
	player.active = false
	set_build(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	match id:
		"shop": hud.open_shop(state, tab)
		"pause": hud.open_pause()
		"settings": hud.open_settings(settings)
		"end": hud.open_end(state)
		"end2": hud.open_end(state, true)


# ---------- Einstellungen und Speichern ----------

func _load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(SETTINGS) == OK:
		for k: String in settings:
			settings[k] = c.get_value("s", k, settings[k])
	if settings.lang == "":
		settings.lang = "de" if OS.get_locale_language() == "de" else "en"
	if testing:
		settings.lang = "de"
	T.lang = settings.lang


func _apply_settings() -> void:
	audio.set_volumes(settings.vol, settings.music)
	player.mouse_speed = settings.mouse
	player.cam.fov = settings.fov
	if not testing:
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.full else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)
			if not settings.full:
				DisplayServer.window_set_size(Vector2i(1280, 720))


## 2 = hoch, 1 = mittel, 0 = niedrig
func set_quality(q: int) -> void:
	settings.quality = q
	var e := world.env
	e.ssao_enabled = q >= 1
	e.volumetric_fog_enabled = q >= 2 and RenderingServer.get_current_rendering_method() == "forward_plus"
	get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	get_viewport().scaling_3d_scale = [0.77, 1.0, 1.0][q]
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if q == 0 else Viewport.SCALING_3D_MODE_BILINEAR
	RenderingServer.directional_shadow_atlas_set_size([2048, 2048, 4096][q], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])
	world.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q == 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	world.sun.directional_shadow_max_distance = [36.0, 48.0, 60.0][q]
	world.planet.set_grass([0.25, 0.6, 1.0][q])


## Ruckelt es länger, geht die Grafik von allein eine Stufe herunter
func _watch_speed(dt: float) -> void:
	if testing or settings.quality == 0 or not stress.is_empty() or state.time < 5.0:
		return
	_slow = _slow + dt if dt > 1.0 / 42.0 else maxf(0.0, _slow - dt * 2.0)
	if _slow > 6.0:
		_slow = 0.0
		set_quality(settings.quality - 1)
		_store_settings()
		hud.toast(T.t("q_down") % T.t("q_%d" % settings.quality))


func _store_settings() -> void:
	if testing:
		return
	var c := ConfigFile.new()
	for k: String in settings:
		c.set_value("s", k, settings[k])
	c.save(SETTINGS)


func save_game() -> void:
	if not stress.is_empty() or state.time < 1.0:
		return
	var u := player.up()
	if SaveGame.write(state, {"player": [u.x, u.y, u.z]}):
		_write_report()
	else:
		hud.toast(T.t("save_bad"))
	_save_t = 0.0


func report() -> String:
	var lines: PackedStringArray = ["Steal the Earth, Testversion 2", "Spielzeit: %d:%02d Minuten" % [floori(state.time / 60.0), int(state.time) % 60]]
	if _fps_n > 0:
		lines.append("Bilder pro Sekunde im Schnitt: %d" % roundi(_fps_n / _fps_sum))
	if state.milestones.has("house_gone"):
		lines.append("Danach weitergespielt: %d:%02d Minuten" % [floori((state.time - state.milestones.house_gone) / 60.0), int(state.time - state.milestones.house_gone) % 60])
	lines.append("Grafik: %s, %s" % [T.t("q_%d" % settings.quality), RenderingServer.get_current_rendering_method()])
	lines.append("Fabrik: %d Gebäude, %d Euro pro Minute" % [state.factory.b.size(), roundi(state.factory.income)])
	lines.append("Verdient: %d Euro, abgetragen: %s %%" % [state.earned, String.num(state.share() * 100.0, 4)])
	for m: String in state.milestones:
		var t: float = state.milestones[m]
		lines.append("%02d:%02d  %s" % [floori(t / 60.0), int(t) % 60, m])
	return "\n".join(lines)


func _write_report() -> void:
	var f := FileAccess.open(SaveGame.REPORT.replace(".txt", SaveGame.suffix + ".txt"), FileAccess.WRITE)
	if f != null:
		f.store_string(report())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "play" and not testing and hud.window_id == "":
		open_window("pause")


func quit_game() -> void:
	if mode != "title":
		save_game()
	get_tree().quit()


# ---------- Knöpfe ----------

func _on_action(id: String, arg: Variant) -> void:
	audio.play("click", 0.7)
	match id:
		"play":
			start_play()
		"new":
			hud.open_confirm()
		"example":
			_open_example()
		"tab":
			open_window("shop", arg)
		"tech":
			if state.unlock(arg):
				hud.open_shop(state, "tree")
				hud.tree_info.text = "%s. %s" % [T.t("tech_ok") % T.t("i_" + arg), T.t("tech_" + GameState.tech(arg).kind)]
		"up":
			if state.upgrade(arg):
				hud.open_shop(state, "up")
		"new_yes":
			SaveGame.clear()
			_new_world({})
			start_play()
		"title":
			show_title()
		"settings":
			back_to = hud.window_id
			open_window("settings")
		"back":
			_store_settings()
			if back_to == "title":
				hud.open_title(SaveGame.exists())
			else:
				open_window("pause")
		"close":
			resume()
		"menu":
			stop_stress()
			save_game()
			if example:
				_leave_example()
			show_title()
		"quit":
			quit_game()
		"report":
			DisplayServer.clipboard_set(report())
			resume()
			hud.toast(T.t("report_ok"))
		"set":
			settings[arg[0]] = arg[1]
			_apply_settings()
		"toggle":
			if arg == "full":
				settings.full = not settings.full
				_apply_settings()
			elif arg == "quality":
				set_quality((settings.quality + 2) % 3)
			else:
				settings.lang = "en" if T.lang == "de" else "de"
				T.lang = settings.lang
				hud.build()
				hud.play.visible = mode != "title"
				world.hq.refresh()
			hud.open_settings(settings)
		"buy":
			if state.buy(arg):
				world.hq.refresh()
				hud.open_shop(state)


# ---------- Beispiel-Fabrik ----------

## Eine fertige kleine Fabrik zum Ansehen. Sie hat einen eigenen Spielstand.
func _open_example() -> void:
	example = true
	SaveGame.suffix = ("_test" if testing else "") + "_beispiel"
	SaveGame.clear()
	_new_world({})
	Example.fill(state)
	world.settle(true)
	world.station.refresh()
	world.hq.refresh()
	var a := PlanetGrid.START
	player.teleport(Geo.offset(a, Example.VIEW.x, Example.VIEW.y), Geo.offset(a, Example.LOOK.x, Example.LOOK.y) - a)
	start_play()
	hud.show_banner(T.t("example_hi"), T.t("example_hi_d"))


func _leave_example() -> void:
	example = false
	SaveGame.suffix = "_test" if testing else ""
	_new_world(SaveGame.read())


# ---------- Bauen ----------

func buildable() -> Array:
	return Balance.BUILD_ORDER.filter(func(id: String) -> bool: return state.unlocked.has(Balance.BUILD[id].tech))


func set_build(on: bool) -> void:
	if on == build_on:
		return
	build_on = on and not buildable().is_empty() and not state.driving
	_drag = -1
	player.build = build_on
	_ghost.visible = false
	_pointer.visible = false
	world.planet.mat.set_shader_parameter("build_on", 1.0 if build_on else 0.0)
	if build_on:
		audio.play("click", 0.6)
		state.mark("first_build_mode")
	else:
		hud.set_build(false, [], 0, state, "")


func build_id() -> String:
	var ids := buildable()
	build_at = clampi(build_at, 0, ids.size() - 1)
	return ids[build_at]


func build_dir(t: int) -> int:
	return (state.factory.dir_of_view(t, player.fwd) + build_turn) % 4


func _build_tick() -> void:
	var ids := buildable()
	var id := build_id()
	var t := player.far_cell
	var note := ""
	_ghost.visible = t >= 0
	_pointer.visible = false
	if t >= 0:
		var why := state.factory.can_place(t, id)
		if why != "" and not (why == "taken" and _drag >= 0):
			note = T.t("c_" + why)
		if _ghost_id != id:
			_ghost_id = id
			_ghost.mesh = world.factory.meshes(id)[0]
			if _ghost.material_override == null:
				_ghost.material_override = MeshBuilder.material().duplicate()
		_ghost.transform = world.factory.stand(t, build_dir(t))
		_ghost.material_override.set_shader_parameter("ghost", Color(0.75, 0.48, 1.0, 1.0) if why == "" else Color(1.0, 0.25, 0.2, 1.0))
		_ghost.visible = why != "taken"
		var there: Dictionary = state.factory.b.get(t, {"id": id, "dir": build_dir(t)})
		_pointer.visible = not there.id in ["ramp", "wind"]
		_pointer.transform = world.factory.stand(t, there.dir) * Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0, 1.7, -0.9) if there.id == "belt" else Vector3(0, 2.45, -0.15))   # zeigt schräg nach unten auf den Ausgang
		var reach: int = Balance.BUILD[id].get("range", 0)
		world.planet.aim(state.grid.surface(PlanetGrid.cell_dir(t)), true, (reach + 0.5) * FactoryModels.W if reach > 0 else 0.8)
		if _removing and state.factory.b.has(t):
			_remove_at(t)
		elif _drag >= 0 and t != _drag:
			_drag_to(t)
	else:
		world.planet.aim(Vector3.ZERO, false)
	hud.set_build(true, ids, build_at, state, note)


func _place_at(t: int, id: String, dir: int) -> bool:
	if not state.factory.place(t, id, dir):
		return false
	audio.play("hook", 0.45, 0.12)
	var d := PlanetGrid.cell_dir(t)
	for i in 3:
		world.smoke(state.grid.surface(d) + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5), 0.2)
	return true


func build_click() -> void:
	var t := player.far_cell
	if t < 0:
		return
	var id := build_id()
	if state.factory.b.has(t) and id == "belt":
		_drag = t                      # ab hier weiterziehen
		return
	var why := state.factory.can_place(t, id)
	if why != "":
		hud.toast(T.t("c_" + why), Color("#ffd98a"))
		audio.play("full", 0.5, 0.0, 0.3)
		return
	_place_at(t, id, build_dir(t))
	_drag = t if id == "belt" else -1


## Band ziehen: jedes neue Feld bekommt seine Richtung vom Weg der Maus
func _drag_to(t: int) -> void:
	var f := state.factory
	for i in 24:
		if _drag == t:
			return
		var best := 0                  # ein Schritt auf das Ziel zu
		var near := 1e9
		for k in 4:
			var gap := Geo.dist(PlanetGrid.cell_dir(f.step(_drag, k)[0]), PlanetGrid.cell_dir(t))
			if gap < near - 0.01:
				near = gap
				best = k
		var to: Array = f.step(_drag, best)
		if f.b.has(_drag) and f.b[_drag].id == "belt":
			f.turn(_drag, best)
		if f.b.has(to[0]):
			_drag = to[0] if f.b[to[0]].id == "belt" else -1
			if _drag < 0:
				return
			continue
		if not _place_at(to[0], "belt", to[1]):
			_drag = -1
			return
		_drag = to[0]


func _remove_at(t: int) -> void:
	var p := state.grid.surface(PlanetGrid.cell_dir(t))
	if state.factory.remove(t):
		audio.play("whoosh", 0.4)
		world.burst(p + p.normalized() * 0.4, Color("#a566f0"), 5, 2.4, 0.5)
		hud.pulse_money()


func toggle_drive() -> void:
	if not state.has("digger"):
		return
	set_build(false)
	if state.driving:
		var d := (player.pos + player.fwd * 3.2).normalized()
		state.digger_dir = player.up()
		state.driving = false
		if not state.grid.water_at(d):
			player.teleport(d, player.fwd)
		audio.play("whoosh", 0.4)
	else:
		state.driving = true
		audio.play("engine", 0.8, 0.0)
	world.settle(false, player.up())


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and player.active and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.turn(e.relative)
	elif e is InputEventMouseButton and build_on and player.active:
		mouse_build(e.button_index, e.pressed)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and player.active:
		throw_cracker()
	elif e is InputEventKey and e.pressed and not e.echo:
		press(e.physical_keycode)


func mouse_build(button: int, down: bool) -> void:
	match button:
		MOUSE_BUTTON_LEFT:
			if down:
				build_click()
			else:
				_drag = -1
		MOUSE_BUTTON_RIGHT:
			_removing = down
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if down:
				build_at = posmod(build_at + (1 if button == MOUSE_BUTTON_WHEEL_DOWN else -1), buildable().size())
				audio.play("click", 0.4)


func press(k: int) -> void:
	if not stress.is_empty() and hud.window_id == "":
		return                         # während der Messung ändert sich nichts am Spiel
	if mode == "title":
		if k == KEY_ESCAPE and hud.window_id == "settings":
			_on_action("back", null)
		elif k == KEY_ESCAPE and hud.window_id == "confirm":
			show_title()
		return
	match k:
		KEY_ESCAPE:
			if hud.window_id == "settings":
				_on_action("back", null)
			elif hud.window_id != "":
				resume()
			elif mode == "space":
				toggle_space()
			elif build_on:
				set_build(false)
			else:
				open_window("pause")
		KEY_TAB:
			if hud.window_id == "":
				toggle_space()
		KEY_E:
			if hud.window_id == "shop":
				resume()
			elif player.active:
				interact()
		KEY_Q:
			if player.active:
				fetch_hq()
		KEY_K:
			if hud.window_id == "shop":
				resume()
			elif player.active:
				open_window("shop", "tree")
		KEY_B:
			if player.active and state.driving and not buildable().is_empty():
				toggle_drive()         # zum Bauen steigt man aus
				set_build(true)
			elif player.active:
				if buildable().is_empty():
					hud.toast(T.t("c_locked"), Color("#ffd98a"))
				else:
					set_build(not build_on)
		KEY_R:
			if build_on:
				build_turn = (build_turn + 1) % 4
				audio.play("click", 0.5)
				if player.far_cell >= 0 and state.factory.b.has(player.far_cell):
					state.factory.turn(player.far_cell, (state.factory.b[player.far_cell].dir + 1) % 4)
		KEY_F:
			if player.active:
				toggle_drive()
		KEY_F3:
			hud.fps.visible = not hud.fps.visible
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0:
			if build_on:
				var i := 9 if k == KEY_0 else k - KEY_1
				if i < buildable().size():
					build_at = i
					audio.play("click", 0.4)
		KEY_F10:
			if player.active and stress.is_empty():
				start_stress()


# ---------- Weltraum-Blick ----------

func toggle_space() -> void:
	if _busy:
		return
	_busy = true
	set_build(false)
	player.active = false
	var t := create_tween()
	t.tween_property(hud.fade, "color:a", 1.0, 0.16)
	t.tween_callback(func() -> void:
		if mode == "play":
			mode = "space"
			state.mark("first_space")
			_space_t = 0.0
			world.station.zoom = 2.0
			space_cam.current = true
		else:
			_leave_space()
		player.visible = mode == "play"
		world.planet.set_space(mode == "space"))
	t.tween_property(hud.fade, "color:a", 0.0, 0.22)
	t.tween_callback(func() -> void:
		_busy = false
		if hud.window_id == "":
			resume())


func _leave_space() -> void:
	mode = "play"
	world.station.zoom = 1.0
	player.cam.current = true
	player.visible = true
	world.planet.set_space(false)
	world.follow(player)


func _space_view(dt: float) -> void:
	_space_t += dt
	var u := player.up()
	var right := player.side.cross(u).rotated(u, sin(_space_t * 0.12) * 0.12)
	var top := right.cross(u)
	if top.dot(player.side) < 0.0:
		top = -top
	# das Loch schaut leicht nach links oben, damit man die Kugel sieht
	var z := (u + top * -0.38 + right * 0.30).normalized()
	var x := top.cross(z).normalized()
	if x.dot(right) < 0.0:
		x = -x
	var y := z.cross(x)
	var mid := x * 118.0
	space_cam.fov = 42.0
	space_cam.global_transform = Transform3D(Basis(x, y, z), mid + z * 430.0 + y * 14.0)
	world.station.position = x * 236.0
	world.station.basis = Basis(x, y, z) * Basis(Vector3.UP, -0.15)
	world.sun.look_at_from_position((z * 0.8 - x * 0.7 + y * 0.8) * 200.0, Vector3.ZERO, y)
	world.sky_mat.set_shader_parameter("up", y)
	world.sky_mat.set_shader_parameter("space", 1.0)
	for l: Array in [[hud.l_earth, -y * 104.0], [hud.l_vault, x * 236.0 - y * 104.0], [hud.l_you, player.pos * 1.02 + y * 14.0]]:
		var c: Control = l[0]
		var s := space_cam.unproject_position(l[1])
		c.position = s - c.size / 2.0


# ---------- Graben und Benutzen ----------

func _on_hit(cell: int, p: Vector3) -> void:
	var was := state.grid.dug[cell]
	var r := state.dig(cell)
	if r.has("fail"):
		var f: String = r.fail
		if f == "full":
			audio.play("full", 0.8, 0.0, 0.6)
		else:
			audio.play("clink", 0.7, 0.05)
			player.kick(0.8)
			world.burst(p, Color("#eef4ff"), 4, 1.6, 0.35)
		hud.toast(T.t("f_" + f), Color("#ffd98a"))
		return
	var m := "e"
	var sum := 0.0
	for k: String in state.carry:
		sum += r[k]
		if r[k] > r[m]:
			m = k
	if sum < 0.01:
		return
	var id := state.tool_id()
	var big := id != "spoon"
	if m == "s":
		audio.play("stone", 0.8 if id != "hammer" else 0.45, 0.12, 0.05)
	else:
		audio.play("dig_" + m, 0.9 if big else 0.6)
	if id == "digger":
		audio.play("boom", 0.22, 0.1)
	player.show_load(World.mat_color(m))
	player.kick({"spoon": 0.35, "spade": 0.7, "hammer": 0.25, "digger": 1.2}[id])
	world.dig_bits(p, m, {"spoon": 6, "spade": 14, "hammer": 6, "digger": 30}[id], player.eye())
	if was < 0.05 or big:
		world.settle(false, player.up())


func _spots() -> Array:
	var out: Array = []
	var hq := world.hq
	if Geo.dist(player.up(), state.hq_dir) < 11.0:
		for id: String in Hq.SPOTS:
			if (id == "press" or id == "out") and not state.has("press"):
				continue
			out.append({"id": id, "pos": hq.spot(id)})
	if state.house_open() and Geo.dist(player.up(), world.house_dir) < 11.0:
		if state.house_step() == "hook":
			for i in 4:
				if not state.hooks[i]:
					out.append({"id": "hook", "arg": i, "pos": world.spot_hook(i)})
		out.append({"id": "winch", "pos": world.spot_winch()})
	if state.has("digger") and not state.driving and state.digger_dir != Vector3.ZERO and Geo.dist(player.up(), state.digger_dir) < 6.0:
		out.append({"id": "drive", "pos": state.grid.surface(state.digger_dir) + state.digger_dir * 1.4})
	if not state.factory.b.is_empty():
		for t in state.factory.range_cells(PlanetGrid.cell_at(player.up()), 2):
			if state.factory.b.has(t) and state.factory.b[t].id not in ["belt", "splitter"]:
				out.append({"id": "plant", "arg": t, "pos": world.factory.foot(t) + PlanetGrid.cell_dir(t) * 1.0})
	for p: Dictionary in world.near_props(player.up(), 3.2):
		out.append({"id": p.kind, "arg": p, "pos": state.grid.surface(p.d) + p.d * (1.4 if p.kind == "tree" else 0.25)})
	return out


func _find_spot() -> void:
	spot = {}
	var best := 0.0
	var eye := player.cam.global_position
	var look := player.look_dir()
	for s: Dictionary in _spots():
		var to: Vector3 = s.pos - eye
		var reach := 2.4 if s.id == "flower" else (4.6 if s.id == "drive" else 3.4)
		if to.length() > reach:
			continue
		var dot := look.dot(to.normalized())
		var score := dot + (0.0 if s.id in ["flower", "tree"] else 0.12) - to.length() * 0.02
		if dot > (0.94 if s.id in ["flower", "tree"] else 0.72) and score > best:
			best = score
			spot = s
	if spot.is_empty():
		hud.set_prompt("", false)
		return
	var p := _prompt(spot)
	hud.set_prompt(p[0], p[1])


## [Text, mit Taste?]
func _prompt(s: Dictionary) -> Array:
	match s.id:
		"sell":
			if state.carried() < 0.5:
				return [T.t("p_sell_none"), false]
			if state.capsule_free() < 0.01:
				return [T.t("p_capsule_full"), false]
			return [T.t("p_sell") % roundi(state.sell_value()), true]
		"build":
			var part := state.current_part()
			if part.is_empty():
				return [T.t("p_build_done"), false]
			var need := state.missing()
			if state.build_amount() < 0.01:
				var left := T.amounts(need)
				return [T.t("p_capsule_full") if left == "" else T.t("p_build_none") % [T.t("b_" + part.id), left], false]
			if state.capsule_free() < 0.01:
				return [T.t("p_capsule_full"), false]
			var put := {}
			for m: String in need:
				put[m] = minf(need[m], state.carry[m])
			return [T.t("p_build") % T.amounts(put), true]
		"shop":
			return [T.t("p_shop"), true]
		"launch":
			if state.has_part("door"):
				return [T.t("p_launch_auto"), false]
			return [T.t("p_launch"), true] if state.capsule_fill() > 0.01 else [T.t("p_launch_none"), false]
		"press":
			if state.carry.l >= 1.0:
				return [T.t("p_fill") % floori(state.carry.l + 0.01), true]
			var n := floori(state.press_clay / Balance.CLAY_PER_BRICK + 0.001)
			return [T.t("p_crank") % n, true] if n > 0 else [T.t("p_press_none"), false]
		"out":
			var n := floori(state.press_bricks + 0.001)
			if n < 1:
				return [T.t("p_take_none"), false]
			if state.free_space() < 1.0:
				return [T.t("p_take_full"), false]
			return [T.t("p_take") % mini(n, floori(state.free_space() + 0.001)), true]
		"hook":
			return [T.t("p_hook"), true]
		"winch":
			return [T.t("p_winch"), true] if state.house_step() == "lift" else [T.t("p_winch_none"), false]
		"drive":
			return [T.t("p_drive"), true]
		"plant":
			return _plant_prompt(s.arg)
		"tree":
			return [T.t("p_tree") % Balance.TREE_MONEY, true]
		"flower":
			return [T.t("p_flower") % Balance.FLOWER_MONEY, true]
	return ["", false]


func _plant_prompt(t: int) -> Array:
	var f := state.factory
	if not f.b.has(t):
		return ["", false]
	var x: Dictionary = f.b[t]
	match x.id:
		"packer":
			return [T.t("p_pack") % T.amounts(Hud._whole(state.carry)), true] if state.carried() >= 1.0 else [T.t("p_pack_none") % roundi(f.stock(x)), false]
		"sorter":
			return [T.t("p_sorter") % T.t(x.mat), true]
		"ramp":
			return [T.t("p_ramp") % roundi(f.income), false]
		"wind":
			return [T.t("p_power") % [f.demand, f.supply], false]
		"robot1", "robot2":
			var left := 0.0
			for n in f.range_cells(t, Balance.BUILD[x.id].range):
				if state.can_dig(n):
					left += maxf(0.0, Balance.BUILD[x.id].depth - state.grid.dug[n]) * Balance.UNITS_PER_M
			return [T.t("p_robot") % [T.t("i_" + x.id), roundi(left)], false]
	return [T.t("p_machine") % [T.t("i_" + x.id), roundi(f.speed(x.id) * 100.0)], false]


func interact() -> void:
	if spot.is_empty():
		return
	match spot.id:
		"sell":
			if state.sell() > 0.0:
				audio.play("coin", 0.9)
				audio.play("pour", 0.8)
				hud.pulse_money()
				_pour()
			else:
				audio.play("full", 0.6, 0.0)
		"build":
			if state.build() > 0.0:
				audio.play("pour", 1.0)
				audio.play("hook", 0.5)
				_pour()
			else:
				audio.play("full", 0.6, 0.0)
		"shop":
			audio.play("click")
			open_window("shop")
		"launch":
			audio.play("click")
			if not state.has_part("door"):
				state.launch()
		"press":
			if state.press_fill() > 0.0:
				audio.play("pour", 0.9)
				_pour()
		"out":
			if state.press_take() > 0.0:
				audio.play("hook", 0.5)
			world.hq.refresh()
		"hook":
			if state.hook(spot.arg):
				audio.play("hook")
		"drive":
			toggle_drive()
		"plant":
			var x: Dictionary = state.factory.b.get(spot.arg, {})
			if x.get("id", "") == "packer" and state.factory.fill(spot.arg) > 0.0:
				audio.play("pour", 0.9)
				_pour()
			elif x.get("id", "") == "sorter":
				x.mat = Balance.MATS[(Balance.MATS.find(x.mat) + 1) % Balance.MATS.size()]
				audio.play("click")
		"tree", "flower":
			world.take(spot.arg)
			world.settle(false, player.up())


func _pour() -> void:
	world.dig_bits(spot.pos + player.up() * 0.7, "z" if state.carry.z > 1.0 else "e", 8, spot.pos)


func _held(dt: float) -> void:
	_winch_t -= dt
	_crank_t -= dt
	var on := (Input.is_physical_key_pressed(KEY_E) and not testing) or _hold
	if not on or not player.active or spot.is_empty():
		return
	if spot.id == "winch" and state.house_step() == "lift":
		state.crank(dt)
		if _winch_t <= 0.0:
			_winch_t = 0.13
			audio.play("winch", 0.8, 0.1)
	elif spot.id == "press" and state.carry.l < 1.0 and _crank_t <= 0.0:
		_crank_t = Balance.PRESS_HAND
		state.press_crank()


func throw_cracker() -> void:
	if not state.has("cracker"):
		return
	if state.crackers <= 0:
		hud.toast(T.t("f_no_cracker"), Color("#ffd98a"))
		return
	state.crackers -= 1
	audio.play("fuse")
	world.throw_cracker(player.eye() + player.look_dir() * 0.5, player.look_dir() * 9.0 + player.up() * 2.5)


func _on_boom(d: Vector3) -> void:
	audio.play("boom", clampf(1.4 - Geo.dist(d, player.up()) / 40.0, 0.3, 1.0))
	player.kick(3.0)
	world.settle(false, d)


func fetch_hq() -> void:
	var u := player.up()
	var d := (player.pos + player.fwd * 6.5).normalized()
	var ok := not state.grid.water_at(d) and (state.house_gone or Geo.dist(d, world.house_dir) > 7.5)
	for t in state.cells_near(d, Balance.HQ_RADIUS):
		if state.factory.b.has(t):
			ok = false
		if state.grid.blocked.has(t) and not PlanetGrid.cell_dir(t).is_equal_approx(world.house_dir):
			ok = false
	if not ok:
		hud.toast(T.t("f_hq_place"), Color("#ffd98a"))
		return
	world.burst(world.hq.position, Color("#c07bff"), 12, 5.0)
	state.place_hq(d, u - d)
	if state.has("digger") and not state.driving and Geo.dist(d, state.digger_dir) < 7.0:
		state.digger_dir = _free_near(d, 8.0)
	for p: Dictionary in world.near_props(d, 5.2):
		world.take(p)
	world.hq.place()
	world.settle(true)
	world.burst(world.hq.position, Color("#c07bff"), 14, 5.0)
	audio.play("whoosh")


# ---------- Ereignisse aus den Regeln ----------

func _on_event(kind: String, d: Dictionary) -> void:
	if not stress.is_empty() or world == null:
		return
	match kind:
		"launched":
			world.launch_capsule()
			audio.play("launch", 0.8)
		"arrived":
			world.station.refresh()
			world.burst(world.station.position, Color("#ffc94d"), 14, 16.0, 6.0)
			audio.play("arrive", 0.7)
		"part":
			world.station.refresh()
			audio.play("jingle")
			hud.show_banner(T.t("b_ready") % T.t("b_" + d.id), T.t("b_%s_d" % d.id))
			if d.id == "dome":
				_end_in = 7.0
			save_game()
		"bought":
			audio.play("buy")
			if d.id == "digger":
				state.digger_dir = _free_near(state.hq_dir, 8.0)
			if d.id != "refill":
				hud.show_banner(T.t("unlocked") % T.t("i_" + d.id), T.t("i_%s_d" % d.id))
			save_game()
		"tech":
			audio.play("jingle", 0.7)
			hud.toast(T.t("tech_ok") % T.t("i_" + d.id), Hud.VIOLET)
			hud.toast(T.t("tech_" + GameState.tech(d.id).kind))
			save_game()
		"upgraded":
			audio.play("buy")
		"placed":
			world.factory.touch()
			if d.id != "":
				for p: Dictionary in world.near_props(PlanetGrid.cell_dir(d.cell), 1.1):
					world.take(p)
				world.settle(false, PlanetGrid.cell_dir(d.cell))
		"removed":
			world.factory.touch()
		"robot_empty":
			hud.toast(T.t("robot_empty"), Color("#ffd98a"))
			audio.play("order", 0.6)
		"robot_dig":
			world.factory.touch()
			var rp := state.grid.surface(PlanetGrid.cell_dir(d.at))
			if rp.distance_to(player.pos) < 34.0:
				world.dig_bits(rp, d.mat, 3, rp + rp.normalized())
				if rp.distance_to(player.pos) < 12.0:
					audio.play("stone" if d.mat == "s" else "dig_" + d.mat, 0.18, 0.15, 0.12)
		"ramp":
			var up := PlanetGrid.cell_dir(d.cell)
			world.launch_capsule(world.factory.foot(d.cell) + up * 2.2, up)
			audio.play("launch", clampf(0.6 - Geo.dist(up, player.up()) / 60.0, 0.08, 0.6))
		"worked":
			var wd := PlanetGrid.cell_dir(d.cell)
			if Geo.dist(wd, player.up()) < 12.0:
				var what: String = state.factory.b[d.cell].id
				audio.play("stamp" if what == "autopress" else "stone", 0.3, 0.1, 0.1)
				if what == "crusher":
					for i in 3:
						world.smoke(world.factory.foot(d.cell) + wd * 1.7, 0.25)
		"order_new":
			audio.play("order")
			hud.toast(T.t("order_new") % [state.order.n, T.t(state.order.mat)], Hud.VIOLET)
		"order_done":
			audio.play("jingle", 0.6)
			hud.toast(T.t("order_done"), Hud.VIOLET)
		"zone":
			hud.toast(T.t("zone"))
		"brick":
			world.hq.stamp()
			if Geo.dist(player.up(), state.hq_dir) < 15.0:
				audio.play("stamp", 0.6)
		"house_gone":
			world.fly_house()
			audio.play("launch")
			hud.show_banner(T.t("house_go"), "")
			_end_in = 8.0
			save_game()


func _free_near(d: Vector3, r: float) -> Vector3:
	for i in 40:
		var a := i * 0.7
		var p := Geo.offset(d, cos(a) * (r + i * 0.1), sin(a) * (r + i * 0.1))
		if not state.grid.water_at(p) and state.grid.dug_at(p) < 0.4 and not state.grid.blocked.has(PlanetGrid.cell_at(p)) and Geo.dist(p, world.house_dir) > 4.0:
			return p
	return Geo.offset(d, r, 0.0)


func goals() -> Array:
	var out: Array = []
	if not state.order.is_empty():
		out.append([T.t("g_order"), "%s: %d / %d" % [T.t(state.order.mat), floori(state.order.n - state.order.left + 0.01), state.order.n]])
	if not state.milestones.has("first_sale"):
		if not state.milestones.has("first_dig"):
			return [[T.t("g_goal"), T.t("g_dig")]]
		return [[T.t("g_goal"), T.t("g_first_full" if state.free_space() < 0.01 else "g_first_fill")]]
	var list: Array = []
	for it: Dictionary in state.shop_items():
		if it.id != "refill":
			var n := T.t("i_" + it.id)
			var price := state.shop_price(it)
			list.append([T.t("g_shop"), T.t("g_buy") % n if state.money + 0.001 >= price else T.t("g_save") % [n, floori(state.money + 0.001), price]])
			break
	if state.unlocked.has("belt") and not state.milestones.has("first_ramp"):
		list.append([T.t("build_head"), T.t("g_belt")])
	elif state.unlocked.has("robot1") and not state.milestones.has("built_robot1"):
		list.append([T.t("build_head"), T.t("g_robot")])
	elif list.is_empty() or state.money > 400.0:
		for t: Dictionary in Balance.TECH:
			if state.tech_state(t.id) == "ready":
				list.append([T.t("g_tree_head"), T.t("g_tree") % T.t("i_" + t.id)])
				break
	var h := state.house_step()
	if h in ["dig", "hook", "lift"]:
		var t := T.t("g_house_lift")
		if h == "dig":
			t = T.t("g_house_dig") % [state.house_dug(), state.house_cells.size()]
		elif h == "hook":
			t = T.t("g_house_hook") % state.hooks.count(true)
		list.push_front([T.t("g_goal"), t])
	elif not state.current_part().is_empty() and state.has("bag"):
		var name := T.t("b_" + state.current_part().id)
		var left := T.amounts(state.missing())
		var t := T.t("g_part") % [name, left]
		if left == "":
			t = T.t("g_part_way" if state.capsule.is_empty() else "g_part_launch") % name
		list.append([T.t("g_station"), t])
	if list.is_empty():
		list.append([T.t("g_goal"), T.t("g_done")])
	return out + list


# ---------- Ablauf ----------

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if mode == "title":
		world.follow(player)
		world.update(dt, player)
		return
	var paused := hud.window_id in ["pause", "settings", "end", "end2"]
	if not paused:
		if stress.is_empty():
			state.tick(dt)
		player.update(dt)
	if mode == "space":
		_space_view(dt)
	else:
		world.follow(player)
	if not paused:
		world.update(dt, player)
	_watch_speed(dt)
	if player.active and build_on:
		spot = {}
		hud.set_prompt("", false)
		_build_tick()
	elif player.active:
		_find_spot()
		_held(dt)
	else:
		hud.set_prompt("", false)
	if not build_on:
		world.planet.aim(player.aim_pos, player.active and player.aim_cell >= 0 and spot.is_empty(), 1.7 if state.driving else 0.62)
	if not paused and not state.factory.b.is_empty():
		var near := 99.0
		for t in state.factory.range_cells(PlanetGrid.cell_at(player.up()), 3):
			if state.factory.b.has(t):
				near = minf(near, Geo.dist(PlanetGrid.cell_dir(t), player.up()))
		audio.hum(clampf(1.0 - near / 7.0, 0.0, 1.0))
	else:
		audio.hum(0.0)
	if player.thrust:
		for sx: float in [-0.25, 0.25]:
			world.smoke(player.pos + player.up() * 0.5 - player.fwd * 0.3 + player.fwd.cross(player.up()) * sx, 0.16, Color("#ffb060"), 0.5)
		audio.play("jet", 0.5, 0.05, 0.16)
	hud.update(state, dt, mode == "space")
	hud.set_goals(goals() if mode == "play" else [])
	var keys: Array = [["ESC", T.t("k_pause")], ["TAB", T.t("k_space_back" if mode == "space" else "k_space")]]
	if build_on:
		keys = [[T.t("mouse_left"), T.t("k_place")], [T.t("mouse_right"), T.t("k_remove")], ["R", T.t("k_turn")], [T.t("mouse_wheel"), T.t("k_pick")], ["B", T.t("k_build_end")]]
	elif mode == "play":
		if state.milestones.has("first_sale"):
			keys.push_front(["K", T.t("k_tree")])
			keys.push_front(["Q", T.t("k_hq")])
		if not buildable().is_empty():
			keys.push_front(["B", T.t("k_build")])
		if state.has("digger"):
			keys.push_front(["F", T.t("k_drive_end" if state.driving else "k_drive")])
		if state.has("cracker"):
			keys.push_front([T.t("mouse_right"), T.t("k_cracker") % state.crackers])
		if not state.milestones.has("first_sale"):
			keys = [["W A S D", T.t("k_walk")], [T.t("mouse_key"), T.t("k_look")]] + keys
	else:
		keys.pop_front()
	hud.set_keys(keys)
	if dt > 0.0 and not paused:
		_fps_sum += dt
		_fps_n += 1
	if hud.fps.visible:
		hud.fps.text = "%d FPS" % Engine.get_frames_per_second()
	# Schlusskarte: wartet, bis kein Fenster mehr offen ist
	if _end_in > 0.0 and hud.window_id == "" and stress.is_empty():
		_end_in -= dt
		if _end_in <= 0.0:
			var second := state.ended or not state.house_gone
			if second:
				state.ended2 = true
			else:
				state.ended = true
			if mode == "space":
				_leave_space()
			open_window("end2" if second else "end")
	_save_t += dt
	if _save_t > Balance.AUTOSAVE:
		save_game()
	if not stress.is_empty():
		_stress_tick(dt)


# ---------- Belastungstest (F10): volle Welt mit 60 Robotern, ohne den Spielstand zu ändern ----------

func start_stress() -> void:
	world.return_crackers()
	save_game()
	set_build(false)
	player.active = false
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Models.robot()
	mm.instance_count = 60
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3.ONE * -95.0, Vector3.ONE * 190.0)
	add_child(mi)
	stress = {"save": state.to_dict().duplicate(true), "t": 15.0, "n": 0, "worst": 0.0, "mm": mm, "node": mi, "bots": [], "warm": 1.5, "last": 0, "real": 0.0}
	for i in 60:
		stress.bots.append({"d": Geo.offset(player.up(), randf_range(-14, 14), randf_range(2, 26)), "a": randf() * TAU})
	for t in state.cells_near(player.up(), 26.0):
		if not state.grid.is_water(t):
			state.grid.set_dug(t, randf_range(0.0, 1.9))


func _stress_tick(dt: float) -> void:
	for i in 60:
		var b: Dictionary = stress.bots[i]
		b.a += randf_range(-2.0, 2.0) * dt
		var d: Vector3 = Geo.offset(b.d, cos(b.a) * 2.5 * dt, sin(b.a) * 2.5 * dt)
		if Geo.dist(d, player.up()) > 30.0:
			b.a += PI
			d = b.d
		var front: Vector3 = d - b.d if d != b.d else Vector3.UP
		b.d = d
		var c := PlanetGrid.cell_at(d)
		if randf() < dt * 4.0 and not state.grid.is_water(c):
			state.grid.set_dug(c, fmod(state.grid.dug[c] + 0.1, 2.0))
			world.dig_bits(state.grid.surface(d), "e", 3, state.grid.surface(d))
		stress.mm.set_instance_transform(i, Transform3D(Geo.stand(d, front), state.grid.surface(d)))
	# echte Uhrzeit, nicht die begrenzte Spielzeit
	var now := Time.get_ticks_usec()
	dt = (now - stress.last) / 1000000.0 if stress.last > 0 else 0.0
	stress.last = now
	if stress.warm > 0.0:
		stress.warm -= dt
		return
	stress.real += dt
	stress.t -= dt
	stress.n += 1
	stress.worst = maxf(stress.worst, dt)
	hud.toast(T.t("stress") % ceili(stress.t))
	if stress.t <= 0.0:
		var avg := roundi(stress.n / stress.real)
		var low := roundi(1.0 / stress.worst)
		stop_stress()
		hud.show_banner("%d FPS" % avg, T.t("stress_done") % [avg, low])

## Messung beenden und den gemerkten Spielstand wiederherstellen
func stop_stress() -> void:
	if stress.is_empty():
		return
	stress.node.queue_free()
	var save: Dictionary = stress.save.duplicate(true)
	for t in state.grid.dug.size():
		if state.grid.dug[t] > 0.0 and state.grid.is_field(t):
			state.grid.set_dug(t, 0.0)
	state.from_dict(save)
	stress = {}
	world.station.refresh()
	world.hq.place()
	world.hq.refresh()
	world.settle(true)
	if hud.window_id == "":
		resume()
