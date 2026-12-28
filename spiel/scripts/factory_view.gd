class_name FactoryView
extends Node3D
## Zeigt die Fabrik: Bänder, Kisten, Maschinen und fahrende Roboter.

const MAX_ITEMS := 1600
var s: GameState
var f: Factory
var _mm := {}                          # belt, left, right, crate, heap, stack
var _nodes := {}                       # Feld -> {"root", "move", "bot", "arm", "label", ...}
var _meshes := {}
var _pose := {}                        # Feld -> {"in", "out", "mid", "up", "x"}
var _dirty := true
var _phase := 0.0
var _t := 0.0
var _font: Font
var stamped: Array = []                # Felder, an denen gerade eine Maschine fertig wurde


func setup(state: GameState, font: Font) -> void:
	s = state
	f = s.factory
	_font = font
	for k: String in ["belt", "left", "right", "crate", "heap", "stack"]:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_colors = k in ["heap", "stack"]
		match k:
			"belt": m.mesh = FactoryModels.belt()
			"left": m.mesh = FactoryModels.curve(1.0)
			"right": m.mesh = FactoryModels.curve(-1.0)
			"crate": m.mesh = FactoryModels.crate()
			"heap": m.mesh = FactoryModels.heap()
			"stack": m.mesh = FactoryModels.stack()
		m.instance_count = MAX_ITEMS
		m.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = m
		mi.custom_aabb = AABB(Vector3.ONE * -95.0, Vector3.ONE * 190.0)
		add_child(mi)
		_mm[k] = m


func touch() -> void:
	_dirty = true


func meshes(id: String) -> Array:
	if not _meshes.has(id):
		_meshes[id] = FactoryModels.of(id)
	return _meshes[id]


## Fuß eines Gebäudes: Maschinen und Bänder stehen auf dem Boden ihres Feldes
func foot(t: int) -> Vector3:
	var d := PlanetGrid.cell_dir(t)
	return d * (Balance.RADIUS + s.grid.elev[t] - s.grid.dug[t])


func stand(t: int, dir: int) -> Transform3D:
	var a := foot(t)
	var next: int = f.step(t, dir)[0]
	var front := PlanetGrid.cell_dir(next) - a.normalized()
	var k := front.length() * Balance.RADIUS / FactoryModels.W
	return Transform3D(Geo.stand(a.normalized(), front).scaled_local(Vector3.ONE * k), a)


## Wer füttert dieses Band? Gibt die Ankunftsrichtung zurück oder -1
func _feeder(t: int, x: Dictionary) -> int:
	var side := -1
	for k in 4:
		var from: int = f.step(t, k)[0]
		if not f.b.has(from) or k == x.dir:
			continue
		var y: Dictionary = f.b[from]
		var gives: bool = f.step(from, y.dir)[0] == t if not y.id in ["splitter", "sorter"] else true
		if y.id in ["ramp", "wind"] or not gives:
			continue
		var arrive := (k + 2) % 4
		if arrive == x.dir:
			return arrive
		side = arrive if side < 0 else side
	return side


func _rebuild() -> void:
	_dirty = false
	_pose.clear()
	var n := {"belt": 0, "left": 0, "right": 0}
	for t: int in _nodes.keys():
		if not f.b.has(t) or f.b[t].id != _nodes[t].id:
			_nodes[t].root.queue_free()
			if _nodes[t].has("bot"):
				_nodes[t].bot.queue_free()
			_nodes.erase(t)
	for t: int in f.b:
		var x: Dictionary = f.b[t]
		var here := foot(t)
		var up := here.normalized()
		var next: int = f.step(t, x.dir)[0]
		if x.id != "belt":
			var xf := stand(t, x.dir)
			if not _nodes.has(t):
				_make(t, x)
			_nodes[t].root.transform = xf
			_pose[t] = {"mid": here, "up": up, "z": xf.basis.z.normalized()}
			continue
		var from := _feeder(t, x)
		var back: int = f.step(t, (x.dir + 2) % 4)[0]
		var r_out := here.length()
		if f.b.has(next):
			r_out = lerpf(r_out, foot(next).length(), 0.5 if f.b[next].id == "belt" else 1.0)
		var out := (up + PlanetGrid.cell_dir(next)).normalized() * r_out
		var turn: bool = from >= 0 and from != x.dir
		var r_in := here.length()
		if turn:
			back = f.step(t, (from + 2) % 4)[0]
		if from >= 0 and f.b.has(back):
			r_in = lerpf(r_in, foot(back).length(), 0.5 if f.b[back].id == "belt" else 1.0)
		var into := (up + PlanetGrid.cell_dir(back)).normalized() * r_in
		_pose[t] = {"in": into, "out": out, "mid": here, "up": up, "turn": turn}
		var kind := "belt"
		var xf := Transform3D()
		if turn:
			var z := (PlanetGrid.cell_dir(next) - up) * Balance.RADIUS / FactoryModels.W
			var side := (PlanetGrid.cell_dir(back) - up) * Balance.RADIUS / FactoryModels.W
			var right := up.cross(z.normalized())
			kind = "left" if right.dot(side) > 0.0 else "right"
			var mid := ((into + out) * 0.5).length() * 0.5 + here.length() * 0.5
			xf = Transform3D(Basis(right.normalized() * side.length(), up, z), up * mid)
		else:
			var z := (out - into) / FactoryModels.W
			var right := up.cross(z).normalized()
			xf = Transform3D(Basis(right * clampf(z.length(), 0.8, 1.1), z.cross(right).normalized(), z), (into + out) * 0.5)
		if n[kind] < MAX_ITEMS:
			_mm[kind].set_instance_transform(n[kind], xf)
			n[kind] += 1
	for k: String in n:
		_mm[k].visible_instance_count = n[k]


func _make(t: int, x: Dictionary) -> void:
	var root := Node3D.new()
	add_child(root)
	var ms := meshes(x.id)
	var a := MeshInstance3D.new()
	a.mesh = ms[0]
	root.add_child(a)
	var e := {"root": root, "id": x.id, "busy": 0.0}
	if ms.size() > 1:
		var m := MeshInstance3D.new()
		m.mesh = ms[1]
		m.position = FactoryModels.MOVING[x.id]
		if x.id == "mixer":
			m.rotation = Vector3(0.95, 0, 0)
		root.add_child(m)
		e.move = m
	if x.id in ["packer", "ramp"]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("#ffc27a")
		lamp.light_energy = 1.4
		lamp.omni_range = 5.5
		lamp.position = Vector3(0.9, 2.2, 0.9)
		root.add_child(lamp)
	if x.id == "sorter":
		var g := MeshInstance3D.new()
		g.mesh = FactoryModels.heap()
		g.position = Vector3(0, 1.24, -0.12)
		g.scale = Vector3.ONE * 0.85
		var mat := StandardMaterial3D.new()
		mat.roughness = 0.9
		g.material_override = mat
		root.add_child(g)
		e.heap = mat
	if x.id in Factory.ROBOTS:
		var bot := Node3D.new()
		add_child(bot)
		var bm := MeshInstance3D.new()
		bm.mesh = Models.robot(x.id == "robot2")
		bot.add_child(bm)
		e.arms = []
		for sx: float in [-1.0, 1.0]:
			var arm := MeshInstance3D.new()
			arm.mesh = Models.robot_arm()
			arm.position = Vector3(0.44 * sx, 0.62, 0.12)
			bot.add_child(arm)
			e.arms.append(arm)
		if x.id == "robot2":
			bm.scale = Vector3.ONE * 1.25
			for arm: Node3D in e.arms:
				arm.scale = Vector3.ONE * 1.35
				arm.position *= 1.25
		e.bot = bot
		e.pos = foot(t).normalized()
		e.front = Vector3.UP
		e.swing = 0.0
	var l := Label3D.new()
	l.font = _font
	l.font_size = 48
	l.pixel_size = 0.004
	l.outline_size = 18
	l.outline_modulate = Color("#0a0a24")
	l.modulate = Color("#ffd98a")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(0, 2.7, 0)
	l.visible = false
	root.add_child(l)
	e.label = l
	_nodes[t] = e


## Weg einer Kiste auf ihrem Feld
func _item_pos(t: int, it: Dictionary) -> Vector3:
	var p: Dictionary = _pose[t]
	if not p.has("out"):               # Weiche und Sortierer
		var d: Array = f.step(t, (it.from + 2) % 4)
		var edge: Vector3 = (p.up + PlanetGrid.cell_dir(d[0])).normalized() * p.mid.length()
		return edge.lerp(p.mid, minf(1.0, it.p * 1.4)) + p.up * FactoryModels.TOP
	var into: Vector3 = p.in
	if it.from != f.b[t].dir and not p.turn:
		into = (p.up + PlanetGrid.cell_dir(f.step(t, (it.from + 2) % 4)[0])).normalized() * p.mid.length()
	var k: float = it.p
	if it.from == f.b[t].dir:
		return into.lerp(p.out, k) + p.up * FactoryModels.TOP
	var c: Vector3 = p.up * ((into.length() + p.out.length()) * 0.5)     # Kurve über die Feldmitte
	return into.lerp(c, k).lerp(c.lerp(p.out, k), k) + p.up * FactoryModels.TOP


func update(dt: float, eye: Vector3) -> void:
	_t += dt
	if _dirty:
		_rebuild()
	_phase = fposmod(_phase + dt * f.speed("belt"), 60.0)
	MeshBuilder.material().set_shader_parameter("belt_phase", _phase)
	var n := {"crate": 0, "heap": 0, "stack": 0}
	for t: int in f.b:
		var x: Dictionary = f.b[t]
		if not x.has("items") or not _pose.has(t):
			continue
		for it: Dictionary in x.items:
			if n.crate >= MAX_ITEMS:
				break
			var p := _item_pos(t, it)
			if p.distance_squared_to(eye) > 8100.0:
				continue
			var ahead := _item_pos(t, {"p": minf(1.0, it.p + 0.05) if it.p < 0.95 else it.p, "from": it.from})
			var dir := ahead - p
			if dir.length() < 0.001:
				dir = _pose[t].get("out", p + Vector3.UP) - _pose[t].get("in", p)
			var xf := Transform3D(Geo.stand(_pose[t].up, dir), p)
			_mm.crate.set_instance_transform(n.crate, xf)
			n.crate += 1
			var kind := "stack" if it.m in ["z", "b"] else "heap"
			_mm[kind].set_instance_transform(n[kind], xf)
			_mm[kind].set_instance_color(n[kind], World.mat_color(it.m))
			n[kind] += 1
	for k: String in n:
		_mm[k].visible_instance_count = n[k]
	for t: int in _nodes:
		if f.b.has(t):
			_animate(t, _nodes[t], f.b[t], dt, eye)
	stamped.clear()


func _animate(t: int, e: Dictionary, x: Dictionary, dt: float, eye: Vector3) -> void:
	var near: bool = e.root.position.distance_to(eye) < 16.0
	var text := ""
	match x.id:
		"autopress", "crusher", "mixer":
			var run := 1.0 if x.get("busy", false) else 0.0
			e.busy = move_toward(e.busy, run * f.power(), dt * 2.0)
			if x.id == "autopress":
				var k: float = x.work
				e.move.position.y = 1.52 - 0.36 * pow(maxf(0.0, sin(k * PI * 4.0)), 3.0) * run
			elif x.id == "crusher":
				e.move.rotation.x += dt * 5.0 * e.busy
			else:
				e.move.rotate_object_local(Vector3.UP, dt * 2.4 * e.busy)
			if run == 0.0:
				var stuck := false
				for m: String in x.out:
					stuck = stuck or x.out[m] > 0.01
				text = _jam_text(t, x) if stuck else ""
				if not stuck:
					var miss := {}
					for m: String in Balance.BUILD[x.id].in:
						if x.stock.get(m, 0.0) < Balance.BUILD[x.id].in[m] - 0.01:
							miss[m] = Balance.BUILD[x.id].in[m] - x.stock.get(m, 0.0)
					text = T.t("w_wait") % T.names(miss)
		"wind":
			e.move.rotation.z -= dt * 1.7
		"sorter":
			e.heap.albedo_color = World.mat_color(x.mat)
		"robot1", "robot2":
			var goal: Vector3 = PlanetGrid.cell_dir(x.target) if x.target >= 0 and not x.empty else (_pose[t].mid.normalized() if _pose.has(t) else e.pos)
			var gap := Geo.dist(e.pos, goal)
			if gap > 0.02 and absf(e.pos.dot(goal)) < 0.9999999:
				e.front = (e.front as Vector3).lerp(Geo.flat(goal - e.pos, e.pos), minf(1.0, dt * 7.0))
				e.pos = (e.pos as Vector3).slerp(goal, minf(1.0, 2.6 * dt / gap))
			e.swing = fmod(e.swing + dt * 7.0 * f.speed(x.id), TAU)
			var work: bool = x.target >= 0 and not x.empty and gap < 0.8 and x.get("jam", 0.0) < 1.0
			for i in 2:
				e.arms[i].rotation.x = (0.35 + 0.55 * sin(e.swing + i * PI)) if work else -0.4
			var r := Balance.RADIUS + s.grid.height(e.pos)
			if gap < 0.9 and x.empty:
				r = _pose[t].mid.length() + 0.55
			elif f.b.has(PlanetGrid.cell_at(e.pos)):
				r = maxf(r, foot(PlanetGrid.cell_at(e.pos)).length() + 0.5)
			e.r = lerpf(e.get("r", r), r, minf(1.0, dt * 8.0))
			e.bot.transform = Transform3D(Geo.stand(e.pos, e.front), e.pos * e.r)
			text = T.t("w_empty") if x.empty else (_jam_text(t, x) if x.get("jam", 0.0) > 3.0 else "")
	if x.id != "belt" and text == "" and f.power() < 0.99 and Balance.BUILD[x.id].get("power", 0) > 0:
		text = T.t("w_power")
	e.label.visible = near and text != ""
	e.label.text = text


## Warum kommen hier keine Kisten heraus?
func _jam_text(t: int, x: Dictionary) -> String:
	return T.t("w_stuck" if f.b.has(f.step(t, x.dir)[0]) else "w_open")


func robot_pos(t: int) -> Vector3:
	return _nodes[t].bot.position if _nodes.has(t) and _nodes[t].has("bot") else foot(t)
