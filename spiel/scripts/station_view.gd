class_name StationView
extends Node3D
## Die Station: ein runder Banktresor, der aus der geklauten Erde wächst.

const R := 10.0
const RINGS := 7
const UNITS_PER_PANEL := 6.2
var state: GameState
var _shell := MeshInstance3D.new()
var _heap := MeshInstance3D.new()
var _parts := {}
var _wheel: MeshInstance3D
var _house: MeshInstance3D
var _slots: Array = []                 # [phi0, phi1, theta0, theta1]
var _shown := -1
var _size := 0.55
var zoom := 1.0                        # im Weltraum-Blick näher dran


func setup(s: GameState) -> void:
	state = s
	for j in RINGS:                    # von unten nach oben
		var t1 := PI * (RINGS - j) / RINGS
		var t0 := PI * (RINGS - j - 1) / RINGS
		var n := maxi(6, roundi(18.0 * sin((t0 + t1) / 2.0)))
		for k in n:
			var a := TAU * k / n + 0.3
			var mid := a + PI / n
			# vorn bleibt Platz für die Tür, rechts die Öffnung für die Beute
			var front := absf(angle_difference(mid, 0.0)) < 0.55 and j in [2, 3, 4]
			var open := absf(angle_difference(mid, 0.95)) < 0.42 and j in [3, 4, 5]
			if not front and not open:
				_slots.append([a, a + TAU / n, t0, t1])
	var b := MeshBuilder.new()
	for k in 6:                        # Gerüst
		b.ring(R * 0.985, 0.13, Models.at(0, 0, 0, PI / 2, PI * k / 6.0), "signal", 28, 4)
	b.ring(R * 0.985, 0.13, Transform3D.IDENTITY, "signal", 28, 4)
	b.ball(R * 0.3, Transform3D.IDENTITY, "dark")
	b.rod(0.2, 0.2, 7.5, Models.at(3.6, 11.6, 0, 0, 0, -0.6), "signal", 5)   # Kran
	b.rod(0.16, 0.16, 6.0, Models.at(8.6, 14.2, 0, 0, 0, -1.72), "signal", 5)
	b.rod(0.05, 0.05, 2.6, Models.at(11.4, 12.4, 0), "metal", 4)
	for r in 3:
		for q in 2:
			b.box(Vector3(1.0, 0.5, 0.6), Models.at(10.9 + q * 1.1 + (r % 2) * 0.3, 11.0 - r * 0.55, 0), "brick" if (r + q) % 2 else "clay")
	add_child(b.node(false))
	add_child(_heap)
	add_child(_shell)
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parts["antenna"] = _antenna()
	_parts["door"] = _door()
	_parts["guest"] = _guest()
	_parts["balcony"] = _balcony()
	for p: String in _parts:
		add_child(_parts[p])
	_house = Models.garden_house()
	_house.scale = Vector3.ONE * 1.15
	_house.position = Vector3(-10.5, 3.4, 3.0)
	add_child(_house)
	refresh()
	_size = target_size()


func _antenna() -> Node3D:
	var b := MeshBuilder.new()
	b.rod(0.18, 0.1, 5.0, Models.at(-3.4, 11.4, 0, 0, 0, 0.3), "metal", 5)
	b.rod(0.3, 1.7, 0.8, Models.at(-4.2, 14.0, 0.2, 0.7, 0, 0.5), "cream", 9)
	b.rock(0.45, Models.at(-4.5, 14.6, 0.7), "signal", true)
	return b.node(false)


func _door() -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(0, 0, R * 0.9)
	var b := MeshBuilder.new()
	var flat := Models.at(0, 0, 0, PI / 2)
	b.rod(4.9, 4.9, 1.6, flat, "signal", 14)
	b.rod(4.3, 4.3, 1.9, flat, "steel", 14)
	b.rod(3.0, 3.0, 2.15, flat, "dark", 14)
	for k in 14:
		var a := TAU * k / 14.0
		b.rock(0.26, Models.at(sin(a) * 4.55, cos(a) * 4.55, 0.9), "metal")
	n.add_child(b.node(false))
	b = MeshBuilder.new()
	b.ring(1.7, 0.22, flat, "signal", 12, 5)
	for k in 3:
		b.rod(0.14, 0.14, 3.4, Models.at(0, 0, 0, 0, 0, PI * k / 3.0), "signal", 5)
	b.rock(0.5, Transform3D.IDENTITY, "ice", true)
	_wheel = b.node(false)
	_wheel.position.z = 1.4
	n.add_child(_wheel)
	return n


func _guest() -> Node3D:
	var b := MeshBuilder.new()
	b.box(Vector3(4.6, 3.6, 4.4), Models.at(-10.2, 1.0, 3.0), "brick")
	b.box(Vector3(5.0, 0.4, 4.8), Models.at(-10.2, -0.9, 3.0), "signal")
	b.box(Vector3(5.0, 0.4, 4.8), Models.at(-10.2, 2.9, 3.0), "signal")
	for x: float in [-1.2, 1.2]:
		b.box(Vector3(1.3, 1.3, 0.2), Models.at(-10.2 + x, 1.1, 5.25), "warm", true)
	return b.node(false)


func _balcony() -> Node3D:
	var b := MeshBuilder.new()
	b.box(Vector3(5.4, 0.35, 2.2), Models.at(-10.2, -0.9, 6.3), "wood")
	for k in 7:
		b.box(Vector3(0.18, 1.1, 0.18), Models.at(-12.7 + k * 0.84, -0.2, 7.3), "cream")
	b.box(Vector3(5.4, 0.2, 0.25), Models.at(-10.2, 0.4, 7.3), "cream")
	for k in 5:
		b.rock(0.34, Models.at(-12.2 + k, 0.75, 7.3), "leaf2" if k % 2 else "signal")
	return b.node(false)


func target_size() -> float:
	return minf(1.0, 0.62 + 0.38 * state.shell_units() / (UNITS_PER_PANEL * _slots.size()))


func refresh() -> void:
	var units := state.shell_units()
	var n := mini(_slots.size(), floori(units / UNITS_PER_PANEL))
	if units > 0.5:
		n = maxi(1, n)
	if n != _shown:
		_shown = n
		var b := MeshBuilder.new()
		var order := 0.0
		var k := 0
		var run := 0.0
		for i in n:
			order = i * UNITS_PER_PANEL
			while k < state.shell.size() - 1 and run + state.shell[k][1] < order + 0.01:
				run += state.shell[k][1]
				k += 1
			var m: String = state.shell[k][0]
			var c: Color = MeshBuilder.C[{"e": "soil", "l": "clay", "z": "brick"}[m]]
			c = c.lightened(0.05 + 0.1 * float((i * 7) % 5) / 5.0) if i % 9 != 4 else Color("#2f9f63")
			var s: Array = _slots[i]
			b.panel(s[0] + 0.015, s[1] - 0.015, s[2] + 0.015, s[3] - 0.015, R * 0.94, R * (1.0 + 0.012 * ((i * 5) % 3)), c, 2)
		_shell.mesh = b.mesh() if n > 0 else null
	var heap := MeshBuilder.new()
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 5
	var total: float = state.loot.e + state.loot.l + state.loot.z
	var count := mini(60, ceili(sqrt(total) * 1.6)) if total > 0.0 else 0
	for i in count:
		var p := Vector3(rng2.randf_range(-1, 1), rng2.randf_range(-0.6, 0.5), rng2.randf_range(-1, 1)) * 4.2 + Vector3(2.6, 0.0, 2.6)
		var names := ["soil", "clay", "soil", "leaf2", "clay", "brick"]
		heap.rock(rng2.randf_range(0.6, 1.2), Models.at(p.x, p.y, p.z, i, i * 2.0), names[i % 6])
	_heap.mesh = heap.mesh() if count > 0 else null
	for p: String in _parts:
		_parts[p].visible = state.has_part(p)
	_house.visible = state.house_gone


func _process(dt: float) -> void:
	if state == null:
		return
	_size = lerpf(_size, target_size(), minf(1.0, dt * 1.5))
	_wheel.rotation.z += dt * 0.25
	scale = Vector3.ONE * _size * 3.0 * zoom
