class_name Bot
extends Node
## Testlauf: spielt das echte Spiel über dieselben Tasten und Wege wie ein Mensch.
## --bot spielt durch, --shot=Ordner macht unterwegs Bilder.

var main: Main
var shots := ""
var late := false                      # gleich beim Gartenhaus anfangen
var log_lines: PackedStringArray = []


func _ready() -> void:
	var run := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot"):
			run = true
			late = a == "--bot=ende"
		elif a == "--faelle":
			await cases()
			get_tree().quit()
			return
		elif a == "--tempo":
			await tempo()
			get_tree().quit()
			return
		elif a.begins_with("--shot="):
			shots = a.trim_prefix("--shot=")
	await get_tree().process_frame
	if run:
		await play()
	else:
		await pictures()
	get_tree().quit()


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func snap(name: String) -> void:
	if shots == "":
		return
	await frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [shots, name], 0.9)


func wait(t: float) -> void:
	var end := main.state.time + t
	while main.state.time < end:
		await get_tree().process_frame


## Blick auf einen Punkt drehen
func look(p: Vector3, dt := 0.05) -> float:
	var pl := main.player
	var to := p - pl.cam.global_position
	var u := pl.up()
	var f := Geo.flat(to, u)
	var a := pl.fwd.signed_angle_to(f, u)
	var want := asin(clampf(to.normalized().dot(u), -1, 1))
	pl.fwd = pl.fwd.rotated(u, clampf(a, -7.0 * dt, 7.0 * dt)).normalized()
	pl.pitch = move_toward(pl.pitch, want, 5.0 * dt)
	return absf(a) + absf(pl.pitch - want)


func go(target: Vector3, near: float, aim := Vector3.ZERO) -> bool:
	var pl := main.player
	pl.auto = true
	var tries := 0.0
	var last := 1e9
	while tries < 40.0:
		await get_tree().process_frame
		var dt := main.get_process_delta_time()
		tries += dt
		var d := Geo.dist(pl.up(), target)
		if d <= near:
			break
		look(_via(target) * pl.eye().length(), dt)
		pl.in_move = Vector2(0, 1)
		pl.in_run = d > 6.0
		if fmod(tries, 1.5) < dt:
			if d > last - 0.3:             # hängt fest: seitlich ausweichen
				pl.in_move = Vector2(1 if randf() < 0.5 else -1, 0.3)
				for i in 14:
					await get_tree().process_frame
			last = d
	pl.in_move = Vector2.ZERO
	pl.in_run = false
	if aim != Vector3.ZERO:
		for i in 60:
			await get_tree().process_frame
			if look(aim, main.get_process_delta_time()) < 0.02:
				break
	await get_tree().process_frame
	await get_tree().process_frame
	if Geo.dist(pl.up(), target) > near + 0.2:
		note("Hängt fest: noch %.1f m, Höhe %.2f über Boden, in der Luft %s, Zentrale %.1f, Haus %.1f, Winde %.1f, Loch %.2f" % [Geo.dist(pl.up(), target), pl.pos.length() - pl.ground(pl.up()), not pl.on_ground,
			Geo.dist(pl.up(), main.state.hq_dir), Geo.dist(pl.up(), main.world.house_dir), Geo.dist(pl.up(), main.world.winch_dir), main.state.grid.dug_at(pl.up())])
	return Geo.dist(pl.up(), target) <= near + 0.2


## Um Haus und Zentrale herumlaufen statt dagegen
func _via(target: Vector3) -> Vector3:
	var u := main.player.up()
	target = target.normalized()
	for o: Array in [[main.world.house_dir, 3.1], [main.state.hq_dir, 5.6]]:
		var c: Vector3 = o[0]
		if main.state.house_gone and c == main.world.house_dir:
			continue
		var a := Geo.flat(u - c, c)
		var b := Geo.flat(target - c, c)
		var turn := a.signed_angle_to(b, c)
		var near := 1e9
		for k in 9:
			near = minf(near, Geo.dist(u.lerp(target, k / 8.0), c))
		if absf(turn) > 0.7 and near < o[1] - 0.5:
			return (c + a.rotated(c, signf(turn) * 0.6) * (o[1] + 0.3) / Balance.RADIUS).normalized()
	return target


func use(id: String, arg: Variant = null) -> bool:
	for s: Dictionary in main._spots():
		if s.id == id and (arg == null or s.get("arg") == arg):
			var front: Vector3 = s.pos
			if id in Hq.SPOTS:
				front = s.pos + main.world.hq.basis.z * 1.5
			elif id == "hook":
				front = s.pos + (s.pos - main.world.house.position) * 0.9
			else:
				front = s.pos + main.world._winch.basis.z * 1.6
			if not await go(front.normalized(), 0.5, s.pos):
				note("Weg zu %s nicht geschafft" % id)
			await frames(2)
			if main.spot.get("id", "") != id:
				note("Ziel %s nicht erfasst, sondern %s" % [id, main.spot.get("id", "nichts")])
				return false
			main.press(KEY_E)
			await wait(0.4)
			return true
	# zu weit weg: erst hinlaufen, wie ein Mensch auch
	var c := main.world.house_dir if id in ["hook", "winch"] else main.state.hq_dir
	if Geo.dist(main.player.up(), c) > 9.0:
		await go(c, 8.0)
		return await use(id, arg)
	note("Stelle %s nicht gefunden" % id)
	return false


func note(s: String) -> void:
	log_lines.append("%s  %s" % [stamp(), s])
	print(log_lines[-1])


func stamp() -> String:
	return "%02d:%02d" % [int(main.state.time) / 60, int(main.state.time) % 60]


## Graben, bis die Taschen voll sind
func fill(center: Vector3, only: Array = [], limit := 9.0) -> void:
	var st := main.state
	var pl := main.player
	var guard := 0
	var skip := {}
	while st.free_space() > 0.01 and guard < 80:
		guard += 1
		var depth: float = Balance.TOOLS[st.tool_id()].depth
		var best := -1
		var score := 1e9
		for t: int in (only if not only.is_empty() else st.cells_near(center, limit)):
			if skip.has(t) or st.grid.is_water(t) or st.grid.blocked.has(t) or st.hq_cells.has(t) or st.grid.dug[t] > (Balance.HOUSE_DEPTH - 0.02 if not only.is_empty() else depth - 0.06):
				continue
			var s := Geo.dist(PlanetGrid.cell_dir(t), center) + Geo.dist(PlanetGrid.cell_dir(t), pl.up()) * 0.3
			if s < score:
				score = s
				best = t
		if best < 0:
			return
		var d := PlanetGrid.cell_dir(best)
		if Geo.dist(pl.up(), d) > 2.4 or Geo.dist(pl.up(), d) < 0.9:
			var from := pl.up() if Geo.dist(pl.up(), d) > 0.9 else Geo.offset(d, 1.7, 0.3)
			await go((d + Geo.flat(from - d, d) * 1.7 / Balance.RADIUS).normalized(), 0.6)
		for i in 50:
			await get_tree().process_frame
			if look(st.grid.surface(d), main.get_process_delta_time()) < 0.04:
				break
		pl.in_dig = true
		var t0 := st.time
		var goal := depth - 0.05 if only.is_empty() else Balance.HOUSE_DEPTH - 0.02
		while st.free_space() > 0.01 and st.grid.dug[best] < goal and st.time - t0 < 14.0:
			await get_tree().process_frame
			look(st.grid.surface(d), main.get_process_delta_time())
			if pl.aim_cell != best and st.time - t0 > 1.5:
				skip[best] = true
				if guard < 3:
					note("Verdeckt: Ziel %.1f m weg, Loch %.2f, zielt auf %s, Winkel %.2f" % [Geo.dist(pl.up(), d), st.grid.dug[best], "nichts" if pl.aim_cell < 0 else "%.1f m, Loch %.2f, Zentrale %s" % [Geo.dist(PlanetGrid.cell_dir(pl.aim_cell), d), st.grid.dug[pl.aim_cell], st.hq_cells.has(pl.aim_cell)], look(st.grid.surface(d), 0.0)])
				break
		pl.in_dig = false
		if st.time - t0 >= 14.0:
			note("Feld ließ sich nicht leeren: %.2f" % st.grid.dug[best])


func unload() -> void:
	var st := main.state
	var next := 1e9
	for it: Dictionary in st.shop_items():
		if not it.id in ["refill", "boots"]:
			next = minf(next, it.price)
	var may_build := st.has("bag") and (st.part < 1 or st.money + st.sell_value() < next * 0.55 or next > 1e8)
	for k in 5:
		if st.carried() < 0.5:
			break
		if st.capsule_free() < 0.01:
			await use("launch")
			continue
		await use("build" if may_build and st.build_amount() > 0.0 else "sell")
	if not st.has_part("door") and st.capsule_fill() > (0.1 if may_build else 34.0):
		await use("launch")


func play() -> void:
	var st := main.state
	st.event.connect(func(k: String, d: Dictionary) -> void:
		if k == "milestone":
			note(d.id))
	SaveGame.clear()
	main._on_action("new_yes", null)
	st = main.state
	st.event.connect(func(k: String, d: Dictionary) -> void:
		if k == "milestone":
			note(d.id))
	main.player.auto = true
	if late:
		st.owned = {"bag": true, "spade": true, "barrow": true, "press": true, "cracker": true}
		st.part = 3
		st.milestones = {"first_dig": 1.0, "first_sale": 2.0}
	await wait(4.0)
	var pit := Geo.offset(PlanetGrid.START, 0.5, 4.0)
	var used := {}
	var said := 0.0
	var fails := 0
	while not st.house_gone and st.time < 1500.0 and fails < 30:
		await get_tree().process_frame
		if st.time > said + 60.0:
			said = st.time
			note("Stand: %d €, %s, Teil %d, Presse %d/%d, %s" % [st.money, st.carry, st.part, st.press_clay, st.press_bricks, main.hud.window_id])
		for it: Dictionary in st.shop_items():
			if not it.id in ["refill", "boots"] and st.money >= it.price:
				await use("shop")
				main._on_action("buy", it.id)
				main.resume()
				await wait(0.5)
				break
		if st.crackers > 0 and not used.has("cracker"):
			used.cracker = true
			await go(pit, 1.0)
			for i in 40:
				await get_tree().process_frame
				look(st.grid.surface(Geo.offset(pit, 0, 6)), 0.05)
			main.throw_cracker()
			await wait(3.0)
			note("Böller: %d Brocken" % st.loose.size())
		match st.house_step():
			"dig":
				if st.free_space() < 5.0:
					await unload()
				await fill(main.world.house_dir, Array(st.house_cells))
				continue
			"hook":
				for i in 4:
					if not st.hooks[i]:
						await use("hook", i)
				continue
			"lift":
				if await use("winch"):
					main._hold = true
					for i in 1500:
						await get_tree().process_frame
						if st.house_gone:
							break
					main._hold = false
				continue
		var need := st.missing()
		if st.has("press") and need.z > 0.0:
			if st.press_bricks >= minf(need.z, 40.0):
				await unload()
				await use("out")
				await unload()
				continue
			if st.carry.l < 20.0 and st.press_clay < 2.0:
				await fill(pit)
				if st.free_space() > 1.0:
					pit = Geo.offset(pit, -4.0, -6.0)
					note("neue Grube")
			if st.carry.l >= 1.0:
				await use("press")
			main._hold = true
			var t0 := st.time
			while st.press_clay >= 2.0 and st.time - t0 < 40.0:
				await get_tree().process_frame
			main._hold = false
			if st.carry.e > 1.0:
				await unload()
			continue
		await fill(pit)
		if st.free_space() > 1.0:
			pit = Geo.offset(pit, -4.0, -6.0)
			note("neue Grube")
		await unload()
	for i in 260:                          # die Spielzeit steht, sobald die Schlusskarte offen ist
		await get_tree().process_frame
	print("--- Ergebnis ---")
	print("Fenster offen: ", main.hud.window_id)
	print(main.report())
	main.save_game()
	var d := SaveGame.read()
	var again := GameState.new()
	again.from_dict(d)
	print("Speichern und Laden gleich: ", absf(again.grid.units - st.grid.units) < 0.5 and is_equal_approx(again.money, st.money) and again.part == st.part and again.house_gone)
	print("BOT: ", "OK" if st.house_gone else "NICHT FERTIG")


## Schwierige Fälle: Schlusskarte bei offenem Fenster, Messung mit Tastendrücken, Hauptmenü
func cases() -> void:
	SaveGame.clear()
	main._on_action("new_yes", null)
	main.player.auto = true
	await wait(2.0)
	var st := main.state
	st.part = 3
	st.owned = {"bag": true, "spade": true, "cracker": true}
	st.crackers = 3
	for t in st.house_cells:
		st.grid.set_dug(t, 1.0)
	var blocked := st.grid.blocked.size()
	st.hooks = [true, true, true, true]
	st.crank(99.0)
	print("Nur das Gartenhaus wird freigegeben: ", st.grid.blocked.size() == blocked - 1)
	await wait(2.0)
	main.open_window("shop")
	await frames(300)
	print("Karte wartet auf den Laden: ", main.hud.window_id == "shop")
	main.resume()
	await frames(200)
	print("Karte kommt danach: ", main.hud.window_id == "end")
	main.resume()
	st.ended = false
	main.save_game()
	main._new_world(SaveGame.read())
	main.start_play()
	main.player.auto = true
	await frames(120)
	print("Karte kommt nach dem Laden: ", main.hud.window_id == "end")
	main.resume()
	st = main.state
	main.throw_cracker()
	main.throw_cracker()
	await frames(5)
	var hq := main.world.hq.position
	var before := JSON.stringify(st.to_dict())
	main.press(KEY_F10)
	for i in 200000:
		await get_tree().process_frame
		if main.stress.is_empty():
			break
		main.press([KEY_Q, KEY_E, KEY_TAB, KEY_ESCAPE][i % 4])
		main.player.in_dig = true
	main.player.in_dig = false
	var after := st.to_dict()
	var was: Dictionary = JSON.parse_string(before)
	var same := true
	for k: String in ["money", "ground", "hq", "carry", "loot", "taken", "loose", "part"]:
		if str(JSON.parse_string(JSON.stringify(after[k]))) != str(was[k]):
			same = false
			print("anders: ", k)
	print("Messung ändert nichts: ", same, ", Zentrale am Platz: ", hq.is_equal_approx(main.world.hq.position), ", Böller zurück: ", st.crackers)
	print("Steuerung wieder frei: ", main.player.active, ", Meldung: ", main.hud.banner.visible)
	main.toggle_space()
	await frames(30)
	main._on_action("menu", null)
	print("Hauptmenü: ", main.hud.window_id, " ", main.mode)
	main._on_action("play", null)
	print("Weiterspielen: ", main.mode, " ", main.player.active)
	main.state.money = 777.0
	main.press(KEY_F10)
	await frames(10)
	main.open_window("pause")
	main.press(KEY_ESCAPE)
	print("ESC schließt die Pause auch beim Messen: ", main.hud.window_id == "" and not main.player.active)
	main.open_window("pause")
	main._on_action("menu", null)
	print("Messung im Hauptmenü beendet: ", main.stress.is_empty(), " ", main.state.money == 777.0)
	main._on_action("new_yes", null)
	await frames(30)
	print("Neues Spiel ist leer: ", main.state.money == 0.0 and main.state.grid.units == 0.0)


## Wie viel Rechenzeit kostet was?
func tempo() -> void:
	await frames(5)
	main.start_play()
	main.state.owned = {"bag": true, "spade": true, "barrow": true, "press": true}
	await frames(5)
	var jobs := {"Regeln": func() -> void: main.state.tick(0.0001), "Figur": func() -> void: main.player.update(0.0001), "Welt": func() -> void: main.world.update(0.0001, main.player),
		"Stellen": main._find_spot, "Anzeige": func() -> void: main.hud.update(main.state, 0.01, false), "Ziele": func() -> void: main.hud.set_goals(main.goals()), "Himmel": func() -> void: main.world.follow(main.player)}
	for k: String in jobs:
		var t := Time.get_ticks_usec()
		for i in 200:
			jobs[k].call()
		print("%s: %.2f ms je Bild" % [k, (Time.get_ticks_usec() - t) / 200000.0])


func pictures() -> void:
	SaveGame.clear()
	main._new_world({})
	main.show_title()
	await frames(20)
	await snap("1_titel")
	main.start_play()
	await frames(5)
	await snap("2_start")
	var st := main.state
	st.time = 100.0
	var pit := Geo.offset(PlanetGrid.START, 0.2, 4.6)
	for t in st.cells_near(pit, 3.4):
		if not st.hq_cells.has(t):
			st.grid.set_dug(t, 1.0 - 0.75 * Geo.dist(PlanetGrid.cell_dir(t), pit) / 3.4)
	st.milestones = {"first_dig": 1.0, "first_sale": 2.0}
	st.owned = {"bag": true}
	st.money = 34.0
	st.carry.e = 17.0
	main.player.pitch = -0.32
	main.player.auto = true
	main.player.in_dig = true
	await frames(24)
	main.player.in_dig = false
	await snap("3_graben")
	main._on_event("part", {"id": "antenna"})
	main.player.teleport(Geo.offset(st.hq_dir, 0.6, -5.4), Vector3.UP)
	for i in 30:
		await get_tree().process_frame
		look(main.world.hq.spot("sell"))
	await snap("3b_verkaufen")
	st.owned = {"bag": true, "spade": true, "barrow": true, "press": true, "cracker": true}
	st.crackers = 4
	st.press_bricks = 7.0
	st.press_clay = 30.0
	for i in 26:
		st.shell.append([["e", "l", "z"][i / 9], 8.0])
		st.installed[["e", "l", "z"][i / 9]] += 8.0
	st.loot.e = 400.0
	st.loot.l = 300.0
	st.part = 3
	main.world.station.refresh()
	main.world.hq.refresh()
	for t in st.cells_near(pit, 4.6):
		if not st.hq_cells.has(t):
			st.grid.set_dug(t, 1.99 - 1.2 * Geo.dist(PlanetGrid.cell_dir(t), pit) / 4.6)
	main.hud.banner.queue_free()
	main.player.teleport(Geo.offset(PlanetGrid.START, 0.5, -0.6), Vector3.UP)
	main.player.pitch = -0.2
	await frames(30)
	await snap("4_spaten")
	main.player.teleport(Geo.offset(st.hq_dir, -1.8, -6.0), Vector3.UP)
	main.player.pitch = -0.05
	main.throw_cracker()
	await frames(62)
	await snap("5_boeller")
	main.open_window("shop")
	await frames(12)
	await snap("6_laden")
	main.resume()
	for t in st.house_cells:
		st.grid.set_dug(t, 1.0)
	st.hooks = [true, true, true, true]
	st.lift = 0.3
	main.player.teleport(Geo.offset(main.world.house_dir, 1.0, -7.5), Vector3.UP)
	main.player.pitch = 0.18
	await frames(20)
	await snap("7_haus")
	st.lift = 0.999
	st.crank(1.0)
	await frames(60)
	await snap("7b_abflug")
	main.toggle_space()
	await frames(60)
	await snap("8_weltraum")
	main.toggle_space()
	await frames(50)
	main.open_window("end")
	await frames(12)
	await snap("9_ende")
	main.open_window("settings")
	await frames(12)
	await snap("10_einstellungen")
	main.resume()
	main.start_stress()
	await frames(60)
	await snap("11_belastung")
