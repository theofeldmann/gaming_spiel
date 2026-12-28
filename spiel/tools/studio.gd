extends Node
## Macht einzelne Bilder, ohne das Spiel durchzuspielen.
## Start: godot --path . -- --bild=Ordner:name1,name2
var main: Main
var dir := ""
var names: PackedStringArray = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bild="):
			var x := a.trim_prefix("--bild=").split(":")
			dir = x[0]
			names = x[1].split(",")
	RenderingServer.render_loop_enabled = false
	run()


func snap(n: String, wait := 14) -> void:
	RenderingServer.render_loop_enabled = false   # nur die letzten Bilder zeichnen, braucht --fixed-fps
	for i in wait * 2:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [dir, n], 0.92)


func hole(d: Vector3, r: float, depth: float) -> void:
	for t in main.state.cells_near(d, r):
		if main.state.grid.is_water(t) or main.state.grid.blocked.has(t) or main.state.hq_cells.has(t):
			continue
		var k := PlanetGrid.cell_dir(t).angle_to(d) * Balance.RADIUS / r
		main.state.grid.set_dug(t, depth * clampf(1.5 - 1.3 * k, 0.0, 1.0))


func look(from: Vector3, to: Vector3, pitch: float) -> void:
	main.player.teleport(from, to - from)
	main.player.pitch = pitch


func run() -> void:
	SaveGame.clear()
	main._new_world({})
	await get_tree().process_frame
	var s := main.state
	var a := PlanetGrid.START
	for n in names:
		match n:
			"titel":
				main.show_title()
				await snap(n)
			"start":
				main.start_play()
				look(Geo.offset(a, 0, -1), Geo.offset(a, 0, 20), -0.12)
				await snap(n)
			"grube":
				main.start_play()
				s.owned = {"bag": true, "spade": true}
				hole(Geo.offset(a, 0.5, 3.5), 5.0, 2.0)
				main.world.settle(true)
				look(Geo.offset(a, -0.5, -1.0), Geo.offset(a, 1, 20), -0.42)
				await snap(n)
			"haus":
				main.start_play()
				look(Geo.offset(main.world.house_dir, 3.0, -7.0), main.world.house_dir, 0.05)
				await snap(n)
			"zentrale":
				main.start_play()
				var hb := Geo.stand(s.hq_dir, s.hq_yaw)
				look((s.hq_dir * Balance.RADIUS + hb.z * 7.0 + hb.x * 1.0).normalized(), s.hq_dir, 0.05)
				await snap(n)
			"meer":
				main.start_play()
				for i in 4000:
					var d := Vector3(sin(i * 1.3), cos(i * 0.7), sin(i * 2.1 + 1.0)).normalized()
					if s.grid.height(d) > 0.1 and s.grid.height(d) < 0.4 and s.grid.water_at(Geo.offset(d, 0, 6)) and s.grid.water_at(Geo.offset(d, 0, 14)):
						look(d, Geo.offset(d, 0, 10), -0.1)
						break
				await snap(n)
			"all":
				main.start_play()
				hole(Geo.offset(a, 0.5, 3.5), 12.0, 2.0)
				s.shell = [["e", 300.0], ["l", 300.0], ["z", 160.0]]
				s.installed = {"e": 300.0, "l": 300.0, "z": 160.0}
				s.part = 3
				main.world.station.refresh()
				main.toggle_space()
				await snap(n, 40)
	get_tree().quit()
