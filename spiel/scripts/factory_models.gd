class_name FactoryModels
extends RefCounted
## Modelle der Fabrik. Ein Feld ist 1,65 m breit, Fahrtrichtung ist +Z.

const W := 1.65
const TOP := 0.46                      # Höhe der Bandfläche

static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


static func at(x: float, y: float, z: float, rx := 0.0, ry := 0.0, rz := 0.0, s := Vector3.ONE) -> Transform3D:
	return MeshBuilder.at(Vector3(x, y, z), Vector3(rx, ry, rz), s)


static func _mesh(n: MeshInstance3D) -> Mesh:
	var m := n.mesh
	n.free()
	return m


static func _legs(b: MeshBuilder, z: float) -> void:
	for s: float in [-1.0, 1.0]:
		b.box(v(0.09, 1.9, 0.09), at(0.52 * s, -0.62, z), "steel", false, 0.02)
	b.box(v(1.04, 0.07, 0.07), at(0, 0.12, z), "steel", false, 0.02)


static func belt() -> ArrayMesh:
	var b := MeshBuilder.new()
	var h := W * 0.5
	b.mat = MeshBuilder.BELT
	b._use("black", false)
	for k in 4:                        # Lauffläche, UV.y = Weg in Feldern
		var z0 := -h + W * k / 4.0
		var z1 := -h + W * (k + 1) / 4.0
		var n := Vector3.UP
		b._t(v(-0.46, TOP, z1), v(0.46, TOP, z1), v(0.46, TOP, z0), n, n, n, Vector2(-0.5, z1 / W), Vector2(0.5, z1 / W), Vector2(0.5, z0 / W))
		b._t(v(-0.46, TOP, z1), v(0.46, TOP, z0), v(-0.46, TOP, z0), n, n, n, Vector2(-0.5, z1 / W), Vector2(0.5, z0 / W), Vector2(-0.5, z0 / W))
	b.mat = -1
	for s: float in [-1.0, 1.0]:
		b.mat = MeshBuilder.PAINT
		b.box(v(0.10, 0.20, W * 1.005), at(0.52 * s, TOP - 0.02, 0), "dark", false, 0.03)
		b.box(v(0.112, 0.035, W * 1.005), at(0.52 * s, TOP + 0.035, 0), "signal", false, 0.012)
		b.mat = -1
		for z: float in [-0.55, 0.0, 0.55]:
			b.rod(0.05, 0.05, 0.03, at(0.585 * s, TOP - 0.06, z, 0, 0, PI / 2), "metal")
	b.box(v(0.9, 0.03, W), at(0, TOP - 0.17, 0), "ink")
	for z: float in [-0.69, 0.69]:
		b.rod(0.075, 0.075, 0.94, at(0, TOP - 0.08, z, 0, 0, PI / 2), "steel")
	_legs(b, 0.0)
	return b.mesh()


## Kurve: kommt von der Seite (side 1 = von +X, -1 = von -X) und fährt nach +Z hinaus
static func curve(side: float) -> ArrayMesh:
	var b := MeshBuilder.new()
	var h := W * 0.5
	var c := v(side * h, 0, h)         # Drehpunkt
	var pt := func(k: float, r: float) -> Vector3:
		var a := k * PI / 2.0
		return c + v(-side * sin(a) * r, 0, -cos(a) * r)
	var n := Vector3.UP
	var seg := 10
	for i in seg:
		var k0 := float(i) / seg
		var k1 := float(i + 1) / seg
		b.mat = MeshBuilder.BELT
		b._use("black", false)
		var y := v(0, TOP, 0)
		var a: Vector3 = pt.call(k0, h - 0.46) + y
		var d: Vector3 = pt.call(k0, h + 0.46) + y
		var e: Vector3 = pt.call(k1, h - 0.46) + y
		var f: Vector3 = pt.call(k1, h + 0.46) + y
		var ua := Vector2(-0.5, k0 * 0.785)
		var ud := Vector2(0.5, k0 * 0.785)
		var ue := Vector2(-0.5, k1 * 0.785)
		var uf := Vector2(0.5, k1 * 0.785)
		if side > 0:
			b._t(a, d, f, n, n, n, ua, ud, uf)
			b._t(a, f, e, n, n, n, ua, uf, ue)
		else:
			b._t(a, f, d, n, n, n, ua, uf, ud)
			b._t(a, e, f, n, n, n, ua, ue, uf)
	b.mat = MeshBuilder.PAINT
	for r: float in [h - 0.52, h + 0.52]:
		var p: Array = []
		var q: Array = []
		var rs: Array = []
		var rq: Array = []
		for i in seg + 1:
			var m: Vector3 = pt.call(float(i) / seg, r)
			p.append(m + v(0, TOP - 0.03, 0))
			q.append(m + v(0, TOP + 0.05, 0))
			rs.append(0.075)
			rq.append(0.045)
		b.tube(p, rs, "dark", 8)
		b.tube(q, rq, "signal", 8)
	b.mat = -1
	_legs(b, 0.15)
	return b.mesh()


static func _base(b: MeshBuilder, w := 1.42) -> void:
	b.box(v(w, 1.9, w), at(0, -0.85, 0), "stone", false, 0.05)
	b.mat = MeshBuilder.PAINT
	b.box(v(w + 0.06, 0.10, w + 0.06), at(0, 0.1, 0), "dark", false, 0.04)
	b.mat = -1


## Kurzes Bandstück als Ein- oder Ausgang
static func _mouth(b: MeshBuilder, z: float, turn := 0.0) -> void:
	var f := at(0, 0, 0, 0, turn)
	b.box(v(0.96, 0.52, 0.18), f * at(0, TOP + 0.2, z), "ink", false, 0.05)
	b.mat = MeshBuilder.PAINT
	b.box(v(1.06, 0.08, 0.2), f * at(0, TOP + 0.50, z), "signal", false, 0.03)
	for s: float in [-1.0, 1.0]:
		b.box(v(0.08, 0.60, 0.2), f * at(s * 0.51, TOP + 0.2, z), "signal", false, 0.03)
	b.mat = -1
	if turn == 0.0:                    # Schild mit leuchtendem Pfeil: hier kommen die Kisten heraus
		b.box(v(0.52, 0.05, 0.56), at(0, TOP + 0.57, z + 0.10), "ink", false, 0.02)
		_arrow(b, TOP + 0.605, 0.0, z + 0.06, "warm")


## Großer Pfeil über der Vorschau im Baumodus
static func pointer() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(v(0.20, 0.06, 0.70), at(0, 0, 0.95), "yellow", true)
	for s: float in [-1.0, 1.0]:
		b.box(v(0.20, 0.06, 0.62), at(s * 0.185, 0, 1.22, 0, -s * 0.78), "yellow", true)
	return b.mesh()


## Pfeil auf dem Dach, damit man die Fahrtrichtung sofort sieht
static func _arrow(b: MeshBuilder, y: float, turn := 0.0, z := 0.0, color := "signal") -> void:
	var f := at(0, y, 0, 0, turn)
	b.box(v(0.09, 0.03, 0.30), f * at(0, 0, z + 0.02), color, true)
	for s: float in [-1.0, 1.0]:
		b.box(v(0.09, 0.03, 0.24), f * at(s * 0.07, 0, z + 0.13, 0, -s * 0.78), color, true)


static func _lamp(b: MeshBuilder, p: Vector3) -> void:
	b.rod(0.06, 0.06, 0.05, MeshBuilder.at(p), "steel")
	b.ball(0.05, MeshBuilder.at(p + v(0, 0.05, 0)), "green", 1, true)


static func splitter() -> Array:
	var b := MeshBuilder.new()
	_base(b)
	b.box(v(1.30, 0.34, 1.30), at(0, 0.30, 0), "dark", false, 0.06)
	b.box(v(1.12, 0.36, 1.12), at(0, 0.96, 0), "white", false, 0.10)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.box(v(0.2, 0.7, 0.2), at(sx * 0.55, 0.62, sz * 0.55), "steel", false, 0.04)
	for t: float in [0.0, PI / 2, -PI / 2]:
		_arrow(b, 1.155, t, 0.28)
	return [b.mesh()]


static func sorter() -> Array:
	var b := MeshBuilder.new()
	_base(b)
	b.box(v(1.30, 0.34, 1.30), at(0, 0.30, 0), "dark", false, 0.06)
	b.box(v(1.12, 0.52, 1.12), at(0, 1.04, 0), "signal", false, 0.12)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.box(v(0.2, 0.7, 0.2), at(sx * 0.55, 0.62, sz * 0.55), "steel", false, 0.04)
	b.ring(0.24, 0.045, at(0, 1.32, -0.12), "metal")
	_arrow(b, 1.315, 0.0, 0.34)
	return [b.mesh()]


static func packer() -> Array:
	var b := MeshBuilder.new()
	_base(b)
	b.box(v(1.30, 1.0, 1.16), at(0, 0.62, -0.08), "dark", false, 0.10)
	b.mat = MeshBuilder.METAL
	b.lathe([Vector2(0.40, 1.1), Vector2(0.44, 1.22), Vector2(0.76, 1.55), Vector2(0.80, 1.60), Vector2(0.75, 1.64), Vector2(0.66, 1.55), Vector2(0.36, 1.25)], at(0, 0, -0.1), "signal", 28)
	b.mat = -1
	b.rod(0.40, 0.40, 0.04, at(0, 1.24, -0.1), "ink")
	b.ring(0.80, 0.022, at(0, 1.61, -0.1), "warm", 24, 6, true)
	_mouth(b, 0.62)
	for k in 4:
		b.box(v(0.22, 0.045, 0.02), at(-0.42 + k * 0.28, 0.30, -0.665, 0, 0, 0.7), "yellow", false, 0.008)
	_lamp(b, v(0.5, 1.12, 0.35))
	return [b.mesh()]


static func ramp() -> Array:
	var b := MeshBuilder.new()
	_base(b)
	b.lathe([Vector2(0.72, 0.1), Vector2(0.70, 0.5), Vector2(0.60, 0.56), Vector2(0.56, 0.62)], Transform3D.IDENTITY, "dark", 32)
	b.box(v(1.0, 0.5, 0.3), at(0, 0.45, -0.62), "dark", false, 0.07)
	_mouth(b, 0.66, PI)
	b.mat = MeshBuilder.METAL
	b.lathe([Vector2(0.52, 0.55), Vector2(0.50, 1.9), Vector2(0.62, 2.0), Vector2(0.64, 2.12), Vector2(0.52, 2.16), Vector2(0.42, 2.05), Vector2(0.40, 1.4)], Transform3D.IDENTITY, "steel", 28)
	b.mat = -1
	for y: float in [0.9, 1.3, 1.7]:
		b.ring(0.515, 0.028, at(0, y, 0), "signal", 24, 6, true)
	for k in 3:
		var a := TAU * k / 3.0 + PI
		b.tube([v(sin(a + 0.6) * 0.62, 0.2, cos(a + 0.6) * 0.62), v(sin(a + 0.6) * 0.60, 1.1, cos(a + 0.6) * 0.60), v(sin(a + 0.6) * 0.50, 1.85, cos(a + 0.6) * 0.50)], [0.045, 0.045, 0.045], "metal", 8)
	return [b.mesh()]


static func autopress() -> Array:
	var b := MeshBuilder.new()
	_base(b)
	b.box(v(1.30, 0.75, 1.30), at(0, 0.48, 0), "steel", false, 0.09)
	b.mat = MeshBuilder.PAINT
	b.box(v(1.34, 0.10, 1.34), at(0, 0.88, 0), "signal", false, 0.04)
	b.mat = -1
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.rod(0.055, 0.055, 1.0, at(sx * 0.5, 1.4, sz * 0.5), "metal")
	b.box(v(1.24, 0.30, 1.24), at(0, 1.95, 0), "dark", false, 0.09)
	b.rod(0.20, 0.17, 0.34, at(0, 2.25, 0), "steel")
	b.ring(0.19, 0.03, at(0, 2.40, 0), "warm", 18, 6, true)
	b.box(v(0.62, 0.05, 0.5), at(0, 0.95, 0), "clay", false, 0.02)
	_mouth(b, 0.64)
	_lamp(b, v(0.45, 2.12, 0.45))
	var r := MeshBuilder.new()         # Stempel
	r.rod(0.12, 0.12, 0.8, at(0, 0.45, 0), "metal")
	r.box(v(0.86, 0.24, 0.78), at(0, 0, 0), "signal", false, 0.06)
	return [b.mesh(), r.mesh()]


static func crusher() -> Array:
	var b := MeshBuilder.new()
	_base(b)
	b.box(v(1.34, 0.85, 1.34), at(0, 0.52, 0), "yellow", false, 0.09)
	b.mat = MeshBuilder.METAL
	for s: float in [-1.0, 1.0]:       # offener Trichter
		b.box(v(0.08, 0.80, 1.36), at(s * 0.62, 1.38, 0, 0, 0, -s * 0.32), "dark", false, 0.03)
		b.box(v(1.36, 0.80, 0.08), at(0, 1.38, s * 0.62, s * 0.32), "dark", false, 0.03)
	b.mat = -1
	b.box(v(1.1, 0.05, 1.1), at(0, 1.0, 0), "ink")
	for k in 5:
		b.box(v(0.22, 0.05, 0.02), at(-0.5 + k * 0.25, 0.25, -0.68, 0, 0, 0.7), "ink", false, 0.008)
	b.rod(0.36, 0.36, 0.12, at(0.73, 0.62, -0.1, 0, 0, PI / 2), "steel")      # Schwungrad
	b.ring(0.33, 0.045, at(0.80, 0.62, -0.1, 0, 0, PI / 2), "red")
	_mouth(b, 0.66)
	_lamp(b, v(-0.5, 0.97, 0.6))
	var r := MeshBuilder.new()         # Zahnwalze, dreht sich um X
	r.rod(0.17, 0.17, 0.94, at(0, 0, 0, 0, 0, PI / 2), "steel")
	for i in 6:
		for k in 7:
			var a := TAU * k / 7.0 + i * 0.4
			r.box(v(0.09, 0.13, 0.09), at(-0.39 + i * 0.156, cos(a) * 0.20, sin(a) * 0.20, a), "metal", false, 0.02)
	return [b.mesh(), r.mesh()]


static func mixer() -> Array:
	var b := MeshBuilder.new()
	_base(b)
	b.box(v(1.34, 0.5, 1.34), at(0, 0.36, 0), "yellow", false, 0.09)
	for s: float in [-1.0, 1.0]:
		b.tube([v(s * 0.60, 0.5, 0.40), v(s * 0.66, 1.25, 0.0), v(s * 0.60, 0.5, -0.40)], [0.07, 0.08, 0.07], "steel", 10)
		b.rod(0.14, 0.14, 0.12, at(s * 0.68, 1.27, 0, 0, 0, PI / 2), "dark")
	_mouth(b, 0.66)
	_lamp(b, v(0.52, 0.62, 0.58))
	var r := MeshBuilder.new()         # Trommel, dreht sich um ihre Achse
	r.lathe([Vector2(0, -0.62), Vector2(0.26, -0.60), Vector2(0.46, -0.42), Vector2(0.55, -0.08), Vector2(0.52, 0.18), Vector2(0.34, 0.56), Vector2(0.28, 0.74), Vector2(0.32, 0.78), Vector2(0.25, 0.78), Vector2(0.22, 0.6)], Transform3D.IDENTITY, "concrete", 28)
	r.mat = MeshBuilder.PAINT
	for k in 3:
		var p: Array = []
		var q: Array = []
		for i in 9:
			var y := -0.42 + i * 0.105
			var a := TAU * k / 3.0 + i * 0.36
			var w := lerpf(0.55, 0.36, absf(y - 0.0) / 0.55 * 0.9)
			p.append(v(sin(a) * w, y, cos(a) * w))
			q.append(0.035)
		r.tube(p, q, "signal", 6)
	return [b.mesh(), r.mesh()]


static func dock(big := false) -> Array:
	var b := MeshBuilder.new()
	_base(b)
	b.box(v(1.30, 0.42, 1.0), at(0, 0.36, 0.12), "dark", false, 0.08)
	b.box(v(1.20, 1.0, 0.24), at(0, 0.95, -0.52), "yellow" if big else "white", false, 0.10)
	b.box(v(0.8, 0.5, 0.05), at(0, 1.02, -0.38), "ink", false, 0.02)
	b.box(v(0.5, 0.05, 0.03), at(0, 1.12, -0.35), "green", true)
	b.box(v(0.34, 0.05, 0.03), at(-0.08, 1.0, -0.35), "green", true)
	b.tube([v(0.5, 1.4, -0.52), v(0.52, 1.9, -0.52), v(0.52, 2.2, -0.52)], [0.03, 0.02, 0.012], "metal", 6)
	b.ball(0.055, at(0.52, 2.24, -0.52), "signal", 1, true)
	_mouth(b, 0.64)
	for s: float in [-1.0, 1.0]:       # Auffahrt
		b.box(v(0.24, 0.05, 0.6), at(s * 0.92, 0.14, 0.1, 0, 0, -s * 0.5), "steel", false, 0.02)
	return [b.mesh()]


static func wind() -> Array:
	var b := MeshBuilder.new()
	_base(b, 1.1)
	b.lathe([Vector2(0.34, 0.1), Vector2(0.22, 0.4), Vector2(0.14, 1.4), Vector2(0.10, 4.5), Vector2(0, 4.5)], Transform3D.IDENTITY, "white", 20)
	b.ring(0.19, 0.025, at(0, 1.0, 0), "signal", 18, 6, true)
	b.box(v(0.30, 0.30, 0.70), at(0, 4.6, -0.02), "white", false, 0.13)
	b.box(v(0.05, 0.36, 0.30), at(0, 4.8, -0.42), "signal", false, 0.02)
	var r := MeshBuilder.new()
	r.lathe([Vector2(0.16, -0.06), Vector2(0.15, 0.05), Vector2(0.08, 0.17), Vector2(0, 0.20)], at(0, 0, 0, PI / 2), "signal", 18)
	for k in 3:
		var f := at(0, 0, 0, 0, 0, TAU * k / 3.0)
		r.box(v(0.20, 0.85, 0.035), f * at(0.03, 0.55, 0, 0, 0.3), "white", false, 0.016)
		r.box(v(0.13, 0.75, 0.028), f * at(0.01, 1.30, 0, 0, 0.18), "white", false, 0.013)
		r.box(v(0.09, 0.16, 0.03), f * at(0.0, 1.70, 0, 0, 0.12), "signal", false, 0.013)
	return [b.mesh(), r.mesh()]


static func crate() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(v(0.56, 0.06, 0.56), at(0, 0.03, 0), "wood", false, 0.015)
	for s: float in [-1.0, 1.0]:
		for y: float in [0.11, 0.21]:
			b.box(v(0.60, 0.085, 0.035), at(0, y, s * 0.28), "wood", false, 0.012)
			b.box(v(0.035, 0.085, 0.60), at(s * 0.28, y, 0), "wood", false, 0.012)
		for r: float in [-1.0, 1.0]:
			b.box(v(0.06, 0.26, 0.06), at(s * 0.28, 0.13, r * 0.28), "steel", false, 0.015)
	return b.mesh()


static func heap() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.mat = MeshBuilder.STONE
	b.rock(0.25, at(0, 0.14, 0, 0, 0, 0, v(1, 0.7, 1)), "white")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for i in 9:
		b.rock(rng.randf_range(0.08, 0.13), at(rng.randf_range(-0.16, 0.16), 0.23 + rng.randf() * 0.09, rng.randf_range(-0.16, 0.16)), "white")
	return b.mesh()


static func stack() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.mat = MeshBuilder.STONE
	for y in 2:
		for i in 3:
			b.box(v(0.44, 0.13, 0.135) if y == 0 else v(0.135, 0.13, 0.44), at(0 if y == 0 else (i - 1) * 0.15, 0.14 + y * 0.14, (i - 1) * 0.15 if y == 0 else 0), "white", false, 0.018)
	return b.mesh()


static func of(id: String) -> Array:
	match id:
		"belt": return [belt()]
		"splitter": return splitter()
		"sorter": return sorter()
		"packer": return packer()
		"ramp": return ramp()
		"autopress": return autopress()
		"crusher": return crusher()
		"mixer": return mixer()
		"robot1": return dock()
		"robot2": return dock(true)
		"wind": return wind()
	return []


## Wo das bewegliche Teil sitzt
const MOVING := {"autopress": Vector3(0, 1.45, 0), "crusher": Vector3(0, 1.22, 0), "mixer": Vector3(0, 1.27, 0.02), "wind": Vector3(0, 4.62, 0.36)}


# ---------- Minibagger ----------

static func digger_body() -> ArrayMesh:
	var b := MeshBuilder.new()
	for s: float in [-1.0, 1.0]:
		b.mat = MeshBuilder.RUBBER
		b.box(v(0.40, 0.55, 2.2), at(0.78 * s, 0.28, 0), "black", false, 0.26)
		b.mat = -1
		for z: float in [-0.75, -0.25, 0.25, 0.75]:
			b.rod(0.17, 0.17, 0.06, at(0.99 * s, 0.26, z, 0, 0, PI / 2), "steel")
	b.box(v(1.3, 0.25, 1.4), at(0, 0.5, 0), "steel", false, 0.05)
	b.rod(0.5, 0.5, 0.16, at(0, 0.7, 0), "dark")
	b.box(v(1.7, 0.75, 1.5), at(0, 1.15, -0.45), "signal", false, 0.18)
	b.box(v(1.5, 0.35, 0.5), at(0, 1.65, -0.95), "dark", false, 0.12)
	b.rod(0.06, 0.06, 0.4, at(0.5, 1.95, -0.95), "steel")
	for s: float in [-1.0, 1.0]:       # Überrollkäfig
		b.tube([v(-0.35 + s * 0.42, 1.5, 0.35), v(-0.35 + s * 0.42, 2.7, 0.15), v(-0.35 + s * 0.42, 2.75, -0.55), v(-0.35 + s * 0.42, 1.6, -0.75)], [0.045, 0.045, 0.045, 0.045], "dark", 8)
	b.box(v(1.0, 0.08, 0.9), at(-0.35, 2.78, -0.2), "signal", false, 0.035)
	b.mat = MeshBuilder.CLOTH
	b.box(v(0.5, 0.14, 0.5), at(-0.35, 1.6, -0.3), "ink", false, 0.06)
	b.box(v(0.5, 0.6, 0.12), at(-0.35, 1.9, -0.55), "ink", false, 0.06)
	b.mat = -1
	for s: float in [-1.0, 1.0]:
		b.ball(0.09, at(-0.35 + s * 0.35, 2.68, 0.3), "warm", 1, true)
	return b.mesh()


## Ausleger mit Schaufel, Drehpunkt im Ursprung, zeigt nach +Z
static func digger_arm() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(v(0.24, 0.30, 1.5), at(0, 0.42, 0.62, -0.62), "signal", false, 0.06)
	b.ball(0.14, at(0, 0.88, 1.24), "steel")
	b.box(v(0.19, 0.22, 1.25), at(0, 0.45, 1.66, 0.82), "signal", false, 0.05)
	b.limb(v(0, 0.28, 0.35), v(0, 0.98, 0.95), 0.06, 0.04, "metal")
	b.limb(v(0, 1.08, 1.2), v(0, 0.62, 1.78), 0.055, 0.04, "metal")
	b.mat = MeshBuilder.METAL
	b.box(v(0.80, 0.09, 0.55), at(0, -0.20, 2.12, 0.35), "steel", false, 0.03)
	b.box(v(0.80, 0.50, 0.08), at(0, 0.05, 2.28, 0.25), "steel", false, 0.03)
	for s: float in [-1.0, 1.0]:
		b.box(v(0.06, 0.42, 0.50), at(0.38 * s, 0.0, 2.10, 0.35), "steel", false, 0.025)
	for k in 5:
		b.box(v(0.07, 0.05, 0.20), at(-0.32 + k * 0.16, -0.30, 1.82, 0.4), "metal", false, 0.02)
	return b.mesh()


# ---------- Dinge nur für die Bildchen im Laden ----------

static func icon(id: String) -> Array:
	var b := MeshBuilder.new()
	match id:
		"spoon": return [_mesh(Models.spoon())]
		"spade", "power": return [_mesh(Models.spade())]
		"hammer", "speed": return [_mesh(Models.jackhammer())]
		"cracker", "refill":
			return [_mesh(Models.cracker())]
		"barrow": return [_mesh(Models.barrow())]
		"press": return [_mesh(Models.press())]
		"digger": return [digger_body(), digger_arm(), v(0.35, 1.0, 0.4)]
		"wide":
			return [digger_arm()]
		"robot": return [Models.robot()]
		"robot1": return [dock()[0], Models.robot(), v(0, 0.6, 0.15)]
		"robot2": return [dock(true)[0], Models.robot(true), v(0, 0.6, 0.15)]
		"beltspeed": return [curve(1.0)]
		"bag", "room":
			b.mat = MeshBuilder.CLOTH
			b.lathe([Vector2(0, 0), Vector2(0.42, 0.02), Vector2(0.60, 0.22), Vector2(0.62, 0.50), Vector2(0.46, 0.86), Vector2(0.20, 1.04), Vector2(0.16, 1.10), Vector2(0.27, 1.26), Vector2(0.24, 1.28), Vector2(0.10, 1.16)], Transform3D.IDENTITY, "sack", 28)
			b.ring(0.18, 0.035, at(0, 1.08, 0), "signal")
			b.rock(0.12, at(0.5, 0.1, 0.55), "clay")
			b.rock(0.09, at(0.25, 0.07, 0.68), "soil")
		"boots", "legs":
			for s: float in [-1.0, 1.0]:
				b.mat = MeshBuilder.CLOTH
				b.lathe([Vector2(0.17, 0.42), Vector2(0.18, 0.7), Vector2(0.21, 1.0), Vector2(0.19, 1.02), Vector2(0.14, 0.9)], at(s * 0.28, 0, -0.1), "signal", 20)
				b.ball(0.21, at(s * 0.28, 0.42, 0.06, 0, 0, 0, v(0.95, 0.75, 1.5)), "signal")
				b.mat = MeshBuilder.RUBBER
				b.box(v(0.36, 0.08, 0.62), at(s * 0.28, 0.27, 0.06), "black", false, 0.035)
				b.mat = MeshBuilder.METAL
				for k in 3:
					b.ring(0.13, 0.026, at(s * 0.28, 0.06 + k * 0.07, 0.04, 0.1), "metal")
		"rocket":
			for s: float in [-1.0, 1.0]:
				b.lathe([Vector2(0.10, 0), Vector2(0.17, -0.12), Vector2(0.15, -0.12), Vector2(0.08, 0.0)], at(s * 0.27, 0.15, 0), "steel", 18)
				b.lathe([Vector2(0.12, 0.14), Vector2(0.22, 0.22), Vector2(0.22, 0.85), Vector2(0.12, 1.08), Vector2(0, 1.14)], at(s * 0.27, 0, 0), "signal", 22)
				b.ring(0.222, 0.02, at(s * 0.27, 0.72, 0), "white")
				b.ball(0.13, at(s * 0.27, 0.0, 0, 0, 0, 0, v(0.8, 1.6, 0.8)), "warm", 1, true)
			b.box(v(0.34, 0.5, 0.2), at(0, 0.6, 0.08), "dark", false, 0.07)
			b.mat = MeshBuilder.CLOTH
			for s: float in [-1.0, 1.0]:
				b.tube([v(s * 0.16, 0.95, 0.12), v(s * 0.22, 0.9, 0.36), v(s * 0.2, 0.4, 0.34), v(s * 0.16, 0.25, 0.14)], [0.04, 0.04, 0.04, 0.04], "wood", 8)
		"price", "u_trade":
			b.mat = MeshBuilder.METAL
			for k in 4:
				b.rod(0.42, 0.42, 0.10, at(sin(k * 2.1) * 0.05, 0.05 + k * 0.11, cos(k * 1.7) * 0.05), "yellow")
			b.rod(0.42, 0.42, 0.10, at(0.5, 0.42, 0.28, 1.25, 0.3), "yellow")
			b.ring(0.33, 0.025, at(0.52, 0.44, 0.33, 1.25, 0.3), "warm")
		"cheap":
			b.mat = MeshBuilder.PAINT
			b.box(v(0.66, 0.95, 0.09), at(0, 0.5, 0, 0, 0, 0.35), "signal", false, 0.04)
			b.ring(0.08, 0.025, at(-0.13, 0.86, 0.03, PI / 2), "metal")
			b.ball(0.08, at(-0.06, 0.62, 0.06), "white")
			b.ball(0.08, at(0.12, 0.32, 0.06), "white")
			b.box(v(0.05, 0.5, 0.03), at(0.03, 0.47, 0.06, 0, 0, -0.35), "white", false, 0.012)
		"reach":
			b.limb(v(-0.5, 0.1, 0), v(0.4, 0.75, 0), 0.05, 0.05, "steel")
			for k in 4:
				b.ring(0.075, 0.02, at(-0.35 + k * 0.2, 0.21 + k * 0.145, 0, 0, 0, -0.95), "signal")
			b.mat = MeshBuilder.CLOTH
			b.ball(0.15, at(0.5, 0.82, 0), "signal")
			for k in 3:
				b.limb(v(0.55, 0.88 - k * 0.07, 0), v(0.78, 1.0 - k * 0.12, 0), 0.045, 0.035, "signal")
		"machine", "u_auto", "u_dig", "u_carry", "u_wide":
			b.mat = MeshBuilder.METAL
			var c: String = {"machine": "steel", "u_auto": "signal", "u_dig": "yellow", "u_carry": "green", "u_wide": "red"}[id]
			b.lathe([Vector2(0.16, -0.11), Vector2(0.40, -0.11), Vector2(0.42, -0.08), Vector2(0.42, 0.08), Vector2(0.40, 0.11), Vector2(0.16, 0.11), Vector2(0.16, -0.11)], at(0, 0.5, 0, PI / 2), c, 30)
			for k in 9:
				var a := TAU * k / 9.0
				b.box(v(0.16, 0.16, 0.20), at(sin(a) * 0.48, 0.5 + cos(a) * 0.48, 0, 0, 0, -a), c, false, 0.03)
		"drill":
			b.mat = MeshBuilder.METAL
			for k in 6:
				b.lathe([Vector2(0.42 - k * 0.07, 0.75 - k * 0.14), Vector2(0.45 - k * 0.07, 0.71 - k * 0.14), Vector2(0.33 - k * 0.055, 0.62 - k * 0.14)], Transform3D.IDENTITY, "metal", 20)
			b.rod(0.45, 0.45, 0.3, at(0, 0.95, 0), "red")
		_:
			return of(id) + ([MOVING[id]] if MOVING.has(id) else [])
	return [b.mesh()]
