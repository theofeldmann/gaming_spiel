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
var settings := {"vol": 0.8, "music": 0.6, "mouse": 1.0, "fov": 72.0, "full": true, "lang": ""}
var spot := {}
var back_to := ""
var testing := false                   # Testlauf: keine Datei, kein Vollbild
var bot: Bot
var stress := {}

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
		if a.begins_with("--bot") or a.begins_with("--shot") or a.begins_with("--bild") or a in ["--tempo", "--faelle"]:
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
	if world != null:
		world.queue_free()
		player.queue_free()
		title_thief.queue_free()
	state = GameState.new()
	state.event.connect(_on_event)
	if not save.is_empty():
		state.from_dict(save)
	_end_in = 4.0 if state.house_gone and not state.ended else -1.0
	world = World.new()
	add_child(world)
	world.setup(state, hud.f7)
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


func open_window(id: String) -> void:
	player.active = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	match id:
		"shop": hud.open_shop(state)
		"pause": hud.open_pause()
		"settings": hud.open_settings(settings)
		"end": hud.open_end(state)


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
	var lines: PackedStringArray = ["Steal the Earth, Testversion 1", "Spielzeit: %d:%02d Minuten" % [floori(state.time / 60.0), int(state.time) % 60]]
	if _fps_n > 0:
		lines.append("Bilder pro Sekunde im Schnitt: %d" % roundi(_fps_n / _fps_sum))
	if state.milestones.has("house_gone"):
		lines.append("Danach weitergespielt: %d:%02d Minuten" % [floori((state.time - state.milestones.house_gone) / 60.0), int(state.time - state.milestones.house_gone) % 60])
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
				if not state.shop_items().is_empty():
					hud.open_shop(state)
				else:
					resume()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and player.active and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.turn(e.relative)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and player.active:
		throw_cracker()
	elif e is InputEventKey and e.pressed and not e.echo:
		press(e.physical_keycode)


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
		KEY_F3:
			hud.fps.visible = not hud.fps.visible
		KEY_F10:
			if player.active and stress.is_empty():
				start_stress()


# ---------- Weltraum-Blick ----------

func toggle_space() -> void:
	if _busy:
		return
	_busy = true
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
	if r.e + r.l < 0.01:
		return
	var m := "l" if r.l > r.e else "e"
	var big := state.has("spade")
	audio.play("dig_" + m, 0.9 if big else 0.6)
	player.show_load(World.mat_color(m))
	player.kick(0.7 if big else 0.35)
	world.dig_bits(p, m, 14 if big else 6, player.eye())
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
		var reach := 3.4 if s.id != "flower" else 2.4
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
		"tree":
			return [T.t("p_tree") % Balance.TREE_MONEY, true]
		"flower":
			return [T.t("p_flower") % Balance.FLOWER_MONEY, true]
	return ["", false]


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
		if state.grid.blocked.has(t) and not PlanetGrid.cell_dir(t).is_equal_approx(world.house_dir):
			ok = false
	if not ok:
		hud.toast(T.t("f_hq_place"), Color("#ffd98a"))
		return
	world.burst(world.hq.position, Color("#c07bff"), 12, 5.0)
	state.place_hq(d, u - d)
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
			save_game()
		"bought":
			audio.play("buy")
			if d.id != "refill":
				hud.show_banner(T.t("unlocked") % T.t("i_" + d.id), T.t("i_%s_d" % d.id))
			save_game()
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
			list.append([T.t("g_shop"), T.t("g_buy") % n if state.money + 0.001 >= it.price else T.t("g_save") % [n, floori(state.money + 0.001), it.price]])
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
	var paused := hud.window_id in ["pause", "settings", "end"]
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
	if player.active:
		_find_spot()
		_held(dt)
	else:
		hud.set_prompt("", false)
	world.planet.aim(player.aim_pos, player.active and player.aim_cell >= 0 and spot.is_empty())
	hud.update(state, dt, mode == "space")
	hud.set_goals(goals() if mode == "play" else [])
	var keys: Array = [["ESC", T.t("k_pause")], ["TAB", T.t("k_space_back" if mode == "space" else "k_space")]]
	if mode == "play":
		if state.has("cracker"):
			keys.push_front([T.t("mouse_right"), T.t("k_cracker") % state.crackers])
		keys.push_front(["Q", T.t("k_hq")])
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
			state.ended = true
			if mode == "space":
				_leave_space()
			open_window("end")
	_save_t += dt
	if _save_t > Balance.AUTOSAVE:
		save_game()
	if not stress.is_empty():
		_stress_tick(dt)


# ---------- Belastungstest (F10): volle Welt mit 60 Robotern, ohne den Spielstand zu ändern ----------

func start_stress() -> void:
	world.return_crackers()
	save_game()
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
