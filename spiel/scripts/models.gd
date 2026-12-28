class_name Models
extends RefCounted
## Alle Figuren, Geräte und Dinge, aus runden Formen zusammengesetzt.

static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


static func at(x: float, y: float, z: float, rx := 0.0, ry := 0.0, rz := 0.0, s := Vector3.ONE) -> Transform3D:
	return MeshBuilder.at(Vector3(x, y, z), Vector3(rx, ry, rz), s)


# ---------- Natur ----------

static func tree(big := true, seed := 1) -> ArrayMesh:
	var b := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	b.tube([v(0, -0.6, 0), v(0.02, 0.1, 0), v(0.07, 0.8, 0.03), v(0.0, 1.5, 0.0), v(0.04, 2.1, 0.02)], [0.26, 0.19, 0.13, 0.10, 0.05], "wood", 10)
	for k in 5:                        # Wurzeln
		var a := TAU * k / 5.0 + 0.4
		b.tube([v(sin(a) * 0.08, 0.16, cos(a) * 0.08), v(sin(a) * 0.26, 0.0, cos(a) * 0.26), v(sin(a) * 0.46, -0.14, cos(a) * 0.46)], [0.09, 0.07, 0.03], "wood", 6)
	var blobs: Array = [[v(0, 2.05, 0), 0.92], [v(0.62, 1.7, 0.22), 0.6], [v(-0.6, 1.75, 0.12), 0.58], [v(0.05, 1.65, -0.6), 0.55], [v(0.05, 1.6, 0.62), 0.5]]
	if big:
		blobs.append([v(0.08, 2.75, -0.08), 0.6])
	for l: Array in blobs:
		b.tube([v(0.02, 1.25, 0), (l[0] as Vector3).lerp(v(0, 1.3, 0), 0.35)], [0.06, 0.02], "wood", 6)
		b.rock(l[1] * 0.74, Transform3D(Basis(), l[0]), Color("#123c2b"), false, 0.12)
	var mid := v(0, 1.95, 0)
	for l: Array in blobs:
		var n := int(170 * l[1] * l[1]) + 40
		for i in n:
			var y := 1.0 - 2.0 * (i + 0.5) / n
			var r := sqrt(1.0 - y * y)
			var a := i * 2.399963
			var d := v(cos(a) * r, y, sin(a) * r)
			d = (d + v(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25))).normalized()
			var p: Vector3 = l[0] + d * l[1] * rng.randf_range(0.72, 1.0)
			var side := d.cross(v(rng.randfn(), rng.randfn(), rng.randfn())).normalized()
			var dir := (d * 0.55 + side.cross(d) * 0.75 + Vector3.DOWN * 0.25).normalized()
			var light := clampf((p.y - 1.2) / 2.2, 0.0, 1.0)
			var c := Color("#1a5a3a").lerp(Color("#5aa84f"), light * 0.75 + rng.randf() * 0.25)
			b.leaf(p, dir, side, rng.randf_range(0.17, 0.28), ((p - mid).normalized() + d * 0.7).normalized(), c)
			b._m = Vector2(MeshBuilder.LEAF, 0)
	for i in b._id.size():             # Farben aus dem Code zählen als Laub
		if b._id[i].x == MeshBuilder.PAINT:
			b._id[i] = Vector2(MeshBuilder.LEAF, 0)
	return b.mesh()


static func flower(color: String) -> ArrayMesh:
	var b := MeshBuilder.new()
	b.tube([v(0, -0.05, 0), v(0.012, 0.12, 0), v(0.0, 0.27, 0.01)], [0.012, 0.010, 0.008], "leaf2", 5)
	for s: float in [1.0, -1.0]:
		b.leaf(v(0, 0.05, 0), v(s * 0.8, 0.6, 0.2).normalized(), v(0, 0, 1), 0.16, v(0, 1, 0), "leaf2")
	b.mat = MeshBuilder.LEAF
	for k in 7:
		var a := TAU * k / 7.0
		var d := v(sin(a), 0.35, cos(a)).normalized()
		b.leaf(v(0, 0.28, 0.01), d, d.cross(Vector3.UP).normalized(), 0.105, (d + Vector3.UP).normalized(), color)
	b.ball(0.026, at(0, 0.295, 0.01, 0, 0, 0, v(1, 0.7, 1)), "warm")
	return b.mesh()


static func bush() -> ArrayMesh:
	var b := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	b.rock(0.33, at(0, 0.18, 0, 0, 0, 0, v(1.2, 0.8, 1)), "leaf", false, 0.1)
	for i in 190:
		var y := 1.0 - 1.2 * (i + 0.5) / 190.0
		var r := sqrt(maxf(0.0, 1.0 - y * y))
		var d := v(cos(i * 2.4) * r, y, sin(i * 2.4) * r)
		var side := d.cross(v(rng.randfn(), rng.randfn(), rng.randfn())).normalized()
		b.leaf(v(0, 0.18, 0) + d * v(0.52, 0.38, 0.45) * rng.randf_range(0.75, 1.0), (d + side.cross(d) * 0.6).normalized(), side, rng.randf_range(0.11, 0.18), (d + Vector3.UP * 0.4).normalized(), "leaf2" if rng.randf() < 0.6 else "leaf")
	return b.mesh()


static func boulder() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.rock(0.5, at(0, 0.12, 0, 0, 0, 0, v(1.2, 0.75, 1)), "stone", false, 0.2)
	b.rock(0.22, at(0.62, 0.05, 0.2), "stone")
	b.rock(0.13, at(-0.55, 0.03, 0.34), "stone")
	return b.mesh()


# ---------- Häuser ----------

## Dach mit Ziegelreihen
static func _roof(b: MeshBuilder, w: float, d: float, y: float, h: float, color: Variant) -> void:
	var rows := 6
	for s: float in [1.0, -1.0]:
		var slope := atan2(h, d * 0.5)
		var len := sqrt(h * h + d * d * 0.25)
		for i in rows:
			var k := (i + 0.5) / rows
			b.box(v(w, 0.07, len / rows * 1.12), at(0, y + h * (1.0 - k) + 0.03, s * d * 0.5 * k, s * (slope + 0.06)), color, false, 0.03)
	b.rod(0.09, 0.09, w * 1.02, at(0, y + h + 0.05, 0, 0, 0, PI / 2), color)
	for s: float in [1.0, -1.0]:       # Giebel
		var x := s * (w * 0.5 - 0.22)
		var a := v(x, y - 0.02, d * 0.5 - 0.22)
		var c := v(x, y - 0.02, -d * 0.5 + 0.22)
		var t := v(x, y + h - 0.12, 0)
		if s > 0:
			b.tri(a, c, t, "cream")
		else:
			b.tri(c, a, t, "cream")


static func _window(b: MeshBuilder, x: float, y: float, z: float, w: float, h: float, turn := 0.0, frame: Variant = "white") -> void:
	var f := at(x, y, z, 0, turn)
	b.box(v(w, h, 0.05), f, "warm", true)
	b.mat = MeshBuilder.PAINT
	for s: float in [-1.0, 1.0]:
		b.box(v(0.09, h + 0.16, 0.14), f * at(s * w * 0.5, 0, 0.02), frame)
		b.box(v(w + 0.16, 0.09, 0.14), f * at(0, s * h * 0.5, 0.02), frame)
	b.box(v(0.05, h, 0.09), f * at(0, 0, 0.02), frame)
	b.box(v(w, 0.05, 0.09), f * at(0, 0.06, 0.02), frame)
	b.box(v(w + 0.3, 0.07, 0.24), f * at(0, -h * 0.5 - 0.08, 0.08), frame)
	b.mat = -1


static func small_house(wall: String, roof: String) -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(v(2.9, 0.5, 2.5), at(0, 0.0, 0), "stone")
	b.mat = MeshBuilder.STONE
	b.box(v(2.7, 2.2, 2.3), at(0, 1.2, 0), wall)
	_roof(b, 3.3, 3.0, 2.25, 1.3, roof)
	b.mat = -1
	b.box(v(0.4, 1.0, 0.4), at(0.8, 3.3, -0.5), "stone")
	b.box(v(0.78, 1.5, 0.1), at(-0.6, 0.95, 1.16), "wood")
	b.ball(0.045, at(-0.35, 0.95, 1.24), "metal")
	_window(b, 0.6, 1.3, 1.16, 0.75, 0.75)
	_window(b, 1.36, 1.3, 0.0, 0.7, 0.7, PI / 2)
	_window(b, -1.36, 1.3, 0.0, 0.7, 0.7, -PI / 2)
	return b.mesh()


static func garden_house() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.box(v(4.1, 0.45, 3.5), at(0, -0.02, 0), "stone", false, 0.06)
	# Bretterwände
	for i in 9:
		b.box(v(3.72, 0.31, 3.12), at(0, 0.36 + i * 0.3, 0), "cream" if i % 2 else Color("#d2c8dc"), false, 0.035)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.box(v(0.2, 2.75, 0.2), at(sx * 1.83, 1.55, sz * 1.53), "wood")
	b.mat = MeshBuilder.STONE
	_roof(b, 4.5, 4.1, 2.85, 1.75, "brick")
	b.mat = -1
	for i in 6:                        # Schornstein aus Ziegeln
		b.box(v(0.52, 0.17, 0.52), at(1.05, 3.6 + i * 0.18, -0.55, 0, 0.03 * (i % 2)), "brick" if i % 2 else Color("#a5442f"), false, 0.02)
	b.box(v(0.64, 0.12, 0.64), at(1.05, 4.7, -0.55), "stone")
	b.rod(0.13, 0.11, 0.3, at(1.05, 4.88, -0.55), "clay")
	b.box(v(1.1, 1.95, 0.12), at(-0.95, 1.2, 1.58), "wood")
	b.mat = MeshBuilder.PAINT
	b.box(v(0.92, 1.8, 0.12), at(-0.95, 1.17, 1.61), "signal")
	for y: float in [0.72, 1.55]:
		b.box(v(0.66, 0.62, 0.06), at(-0.95, y, 1.67), Color("#8f52d6"))
	b.mat = -1
	b.ball(0.06, at(-0.62, 1.12, 1.72), "metal")
	b.box(v(1.2, 0.14, 0.5), at(-0.95, 0.18, 1.95), "stone")
	_window(b, 0.8, 1.75, 1.57, 1.15, 0.95)
	b.box(v(1.45, 0.24, 0.34), at(0.8, 1.02, 1.80), "wood")
	for i in 9:
		var x := 0.2 + i * 0.15
		b.ball(0.075, at(x, 1.24 + 0.03 * (i % 2), 1.80 + 0.05 * (i % 3 - 1)), ["red", "signal", "warm"][i % 3])
		b.leaf(v(x, 1.12, 1.82), v(0.3, 0.8, 0.4).normalized(), v(1, 0, 0), 0.2, v(0, 0.6, 0.8), "leaf2")
	_window(b, -0.9, 1.8, -1.57, 0.9, 0.8, PI)
	_window(b, 1.88, 1.7, 0.2, 0.9, 0.8, PI / 2)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.ring(0.22, 0.045, at(sx * 1.99, 0.55, sz * 1.69, PI / 2, sx * sz * -PI / 4), "metal", 8, 4)
	return b.node()


## Herr Krause, wohnt im Gartenhaus
static func krause() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.ball(0.3, at(0, 0, 0, 0, 0, 0, v(0.95, 1.05, 0.95)), "skin")
	b.mat = MeshBuilder.CLOTH
	b.ball(0.315, at(0, 0.03, -0.04), "white", 1, false, 1.0, 0.5)
	b.tube([v(-0.17, -0.10, 0.23), v(-0.07, -0.06, 0.30), v(0, -0.08, 0.32), v(0.07, -0.06, 0.30), v(0.17, -0.10, 0.23)], [0.02, 0.045, 0.04, 0.045, 0.02], "white", 8)
	b.mat = -1
	b.ball(0.06, at(0, 0.0, 0.31), Color("#e09a7c"))
	for s: float in [-1.0, 1.0]:
		b.ball(0.055, at(0.115 * s, 0.075, 0.245), "white")
		b.ball(0.028, at(0.115 * s, 0.07, 0.29), "black")
		b.ring(0.075, 0.010, at(0.115 * s, 0.07, 0.29, PI / 2), "metal")
		b.ball(0.06, at(0.29 * s, 0.0, 0.0), "skin")
		b.tube([v(0.04 * s, 0.155, 0.29), v(0.115 * s, 0.18, 0.285), v(0.18 * s, 0.155, 0.255)], [0.012, 0.022, 0.01], "white", 6)
	b.mat = MeshBuilder.CLOTH
	b.box(v(0.55, 0.36, 0.34), at(0, -0.44, -0.02), Color("#4c5b86"), false, 0.12)
	b.box(v(0.16, 0.2, 0.05), at(0, -0.36, 0.15), "white")
	return b.node(false)


static func fence() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.mat = MeshBuilder.WOOD
	b.box(v(0.13, 1.25, 0.13), at(0, 0.3, 0), "cream", false, 0.03)
	b.rod(0.11, 0.0, 0.13, at(0, 0.98, 0, 0, PI / 4), "cream", 4)
	for y: float in [0.32, 0.72]:
		b.box(v(0.80, 0.10, 0.05), at(0.38, y, 0), "cream", false, 0.02)
	for x: float in [0.26, 0.52]:
		b.box(v(0.13, 0.95, 0.04), at(x, 0.42, 0.045), "cream", false, 0.02)
	return b.mesh()


static func lantern() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.lathe([Vector2(0, -0.4), Vector2(0.2, -0.4), Vector2(0.2, 0.06), Vector2(0.12, 0.12), Vector2(0.07, 0.3), Vector2(0.055, 2.1), Vector2(0.09, 2.18), Vector2(0.09, 2.24), Vector2(0, 2.24)], Transform3D.IDENTITY, "steel", 14)
	b.box(v(0.25, 0.34, 0.25), at(0, 2.46, 0), "warm", true)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.rod(0.018, 0.018, 0.42, at(0.155 * sx, 2.46, 0.155 * sz), "steel")
	b.lathe([Vector2(0.27, 2.66), Vector2(0.25, 2.70), Vector2(0.1, 2.86), Vector2(0.03, 2.90), Vector2(0.03, 2.98), Vector2(0, 3.0)], Transform3D.IDENTITY, "steel", 14)
	return b.node()


# ---------- Zentrale ----------

static func hq() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.lathe([Vector2(2.5, -0.6), Vector2(2.42, 0.1), Vector2(2.30, 0.16), Vector2(2.22, 1.0), Vector2(2.36, 1.06), Vector2(2.36, 1.24), Vector2(2.22, 1.3)], Transform3D.IDENTITY, "dark", 48)
	b.lathe([Vector2(2.375, 1.10), Vector2(2.395, 1.12), Vector2(2.395, 1.18), Vector2(2.375, 1.20)], Transform3D.IDENTITY, "signal", 48, true)
	b.ball(2.18, at(0, 1.25, 0, 0, 0, 0, v(1, 0.88, 1)), Color("#a8a4d0"), 2, false, 1.0, 0.0)
	b.mat = MeshBuilder.METAL
	for k in 10:                       # Spanten und Nieten
		var a := TAU * k / 10.0 + 0.31
		var pts: Array = []
		var rs: Array = []
		for i in 9:
			var th := i / 8.0 * 1.35
			pts.append(v(sin(a) * cos(th), sin(th) * 0.88, cos(a) * cos(th)) * 2.2 + v(0, 1.25, 0))
			rs.append(0.045)
		b.tube(pts, rs, "dark", 8)
		for i in 3:
			var th := 0.12 + i * 0.3
			for o: float in [-0.09, 0.09]:
				b.ball(0.026, Transform3D(Basis(), v(sin(a + o) * cos(th), sin(th) * 0.88, cos(a + o) * cos(th)) * 2.19 + v(0, 1.25, 0)), "metal")
		b.rod(0.05, 0.05, 0.06, at(sin(a) * 2.24, 0.6, cos(a) * 2.24, PI / 2, a), "metal")
	b.mat = -1
	# Laden: Theke mit Markise
	b.box(v(2.1, 1.35, 0.7), at(0, 1.5, 1.9), "dark", false, 0.08)
	b.box(v(1.72, 0.86, 0.5), at(0, 1.52, 2.06), Color("#2a1c12"))
	b.box(v(1.6, 0.05, 0.05), at(0, 1.92, 2.28), "warm", true)
	b.box(v(2.0, 0.09, 0.62), at(0, 1.04, 2.32), "wood", false, 0.03)
	for k in 5:                        # Regale mit Ware
		b.box(v(0.24, 0.02 + 0.2, 0.2), at(-0.62 + k * 0.31, 1.24, 2.16), ["signal", "red", "wood", "steel", "yellow"][k], false, 0.03)
	b.ball(0.1, at(-0.45, 1.19, 2.42), "metal")
	b.mat = MeshBuilder.CLOTH
	for k in 7:
		b.box(v(0.32, 0.06, 0.8), at(-0.96 + k * 0.32, 2.26, 2.45, 0.42), "signal" if k % 2 == 0 else "white", false, 0.028)
		b.rod(0.16, 0.16, 0.045, at(-0.96 + k * 0.32, 2.08, 2.80, PI / 2), "signal" if k % 2 == 0 else "white")
	b.mat = -1
	# Startrohr
	b.lathe([Vector2(0.74, 2.2), Vector2(0.68, 2.5), Vector2(0.60, 2.7), Vector2(0.56, 3.7), Vector2(0.72, 3.78), Vector2(0.74, 3.95), Vector2(0.60, 3.98), Vector2(0.50, 3.9), Vector2(0.48, 3.2)], at(-0.5, 0, -0.6), "steel", 28)
	b.ring(0.62, 0.035, at(-0.5, 3.2, -0.6), "signal", 20, 5, true)
	for k in 4:
		var a := TAU * k / 4.0 + 0.5
		b.tube([v(-0.5 + sin(a) * 0.62, 3.6, -0.6 + cos(a) * 0.62), v(-0.5 + sin(a) * 0.95, 2.7, -0.6 + cos(a) * 0.95), v(-0.5 + sin(a) * 1.2, 2.3, -0.6 + cos(a) * 1.2)], [0.05, 0.05, 0.05], "metal", 8)
	# Antenne und Lampen
	b.tube([v(1.0, 2.6, -0.4), v(1.02, 3.6, -0.4), v(1.0, 4.35, -0.38)], [0.06, 0.035, 0.018], "metal", 8)
	b.lathe([Vector2(0, 0), Vector2(0.18, 0.03), Vector2(0.34, 0.12), Vector2(0.36, 0.14), Vector2(0.33, 0.14), Vector2(0.17, 0.06), Vector2(0, 0.03)], at(1.02, 3.55, -0.25, 1.0, 0.3), "white", 20)
	b.ball(0.075, at(1.0, 4.42, -0.38), "signal", 1, true)
	for s: float in [-1.0, 1.0]:
		b.lathe([Vector2(0, 0.1), Vector2(0.1, 0.08), Vector2(0.15, -0.02), Vector2(0.13, -0.05)], at(s * 1.25, 1.95, 1.9), "steel", 14)
		b.ball(0.085, at(s * 1.25, 1.9, 1.9), "warm", 1, true)
	return b.node()


## Einwurf links (Beute) und rechts (Einbau)
static func hatch(loot: bool) -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.box(v(1.12, 1.5, 0.92), at(0, 0.45, 0), "dark", false, 0.09)
	b.box(v(1.18, 0.12, 0.98), at(0, 1.18, 0), "steel", false, 0.04)
	b.box(v(1.18, 0.12, 0.98), at(0, -0.1, 0), "steel", false, 0.04)
	b.mat = MeshBuilder.METAL
	b.lathe([Vector2(0.34, 1.2), Vector2(0.36, 1.35), Vector2(0.66, 1.72), Vector2(0.70, 1.76), Vector2(0.66, 1.80), Vector2(0.58, 1.74), Vector2(0.30, 1.40)], Transform3D.IDENTITY, "signal", 24)
	b.mat = -1
	b.rod(0.33, 0.33, 0.04, at(0, 1.38, 0), "ink")
	b.ring(0.70, 0.022, at(0, 1.77, 0), "signal", 24, 6, true)
	if loot:
		b.rod(0.27, 0.27, 0.07, at(0, 0.62, 0.47, PI / 2), "yellow", 10)
		b.ring(0.23, 0.02, at(0, 0.62, 0.51, PI / 2), "warm")
		b.box(v(0.06, 0.24, 0.04), at(0.0, 0.62, 0.51), "wood")
		b.ring(0.10, 0.022, at(0.0, 0.62, 0.52, PI / 2), "wood")
	else:
		for r in 3:
			for q in 2:
				b.box(v(0.27, 0.13, 0.08), at(q * 0.29 - 0.145 + (r % 2) * 0.1 - 0.05, 0.46 + r * 0.15, 0.47), "brick" if (r + q) % 2 else "clay", false, 0.02)
	for s: float in [-1.0, 1.0]:
		for y: float in [0.05, 1.02]:
			b.ball(0.03, at(s * 0.46, y, 0.47), "metal")
	return b.node()


static func lever() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.lathe([Vector2(0.44, -0.3), Vector2(0.44, 0.0), Vector2(0.34, 0.1), Vector2(0.28, 0.75), Vector2(0.40, 0.88), Vector2(0.40, 1.0), Vector2(0.34, 1.04), Vector2(0, 1.04)], Transform3D.IDENTITY, "dark", 24)
	b.ring(0.33, 0.03, at(0, 1.04, 0), "yellow", 20, 6)
	b.lathe([Vector2(0.25, 1.04), Vector2(0.25, 1.14), Vector2(0.20, 1.20), Vector2(0, 1.23)], Transform3D.IDENTITY, "red", 24)
	b.ball(0.05, at(0, 0.6, 0.31), "green", 1, true)
	return b.node()


static func press() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.box(v(2.2, 1.0, 1.5), at(0, 0.3, 0), "steel", false, 0.08)
	b.mat = MeshBuilder.METAL
	b.box(v(2.3, 0.14, 1.6), at(0, 0.85, 0), "signal", false, 0.05)
	b.lathe([Vector2(0.30, 0.9), Vector2(0.32, 1.35), Vector2(0.78, 2.15), Vector2(0.84, 2.2), Vector2(0.80, 2.26), Vector2(0.70, 2.16), Vector2(0.26, 1.4)], at(-0.6, 0, 0), "dark", 28)
	b.ring(0.83, 0.03, at(-0.6, 2.2, 0), "signal", 24, 6)
	b.mat = -1
	b.rod(0.27, 0.27, 0.05, at(-0.6, 1.5, 0), "clay")
	for x: float in [0.25, 1.0]:
		b.rod(0.075, 0.075, 1.6, at(x, 1.6, -0.42), "metal")
	b.box(v(1.1, 0.34, 0.5), at(0.62, 2.35, -0.3), "dark", false, 0.07)
	b.rod(0.16, 0.16, 0.42, at(0.62, 2.45, 0.0), "steel")
	b.ring(0.32, 0.03, at(1.17, 1.15, 0.35, 0, 0, PI / 2), "metal")      # Kurbelrad
	for k in 3:
		b.rod(0.018, 0.018, 0.62, at(1.17, 1.15, 0.35, PI * k / 3.0), "metal")
	b.rod(0.03, 0.03, 0.2, at(1.27, 1.42, 0.35, 0, 0, PI / 2), "wood")
	for k in 4:
		b.box(v(0.3, 0.05, 0.02), at(-0.75 + k * 0.4, 0.5, 0.755, 0, 0, 0.7), "yellow", false, 0.008)
	b.ball(0.05, at(-0.95, 0.7, 0.76), "green", 1, true)
	return b.node()


static func brick() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(v(0.42, 0.2, 0.24), at(0, 0, 0), "brick", false, 0.022)
	return b.mesh()


static func barrow() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.mat = MeshBuilder.METAL          # Wanne
	var o := [[v(-0.34, 0.42, 0.50), v(0.34, 0.42, 0.50), v(0.52, 0.94, 0.86), v(-0.52, 0.94, 0.86)],
		[v(0.34, 0.42, -0.50), v(-0.34, 0.42, -0.50), v(-0.50, 0.90, -0.74), v(0.50, 0.90, -0.74)],
		[v(0.34, 0.42, 0.50), v(0.34, 0.42, -0.50), v(0.50, 0.90, -0.74), v(0.52, 0.94, 0.86)],
		[v(-0.34, 0.42, -0.50), v(-0.34, 0.42, 0.50), v(-0.52, 0.94, 0.86), v(-0.50, 0.90, -0.74)]]
	for q: Array in o:
		b.quad(q[0], q[1], q[2], q[3], "signal")
		b.quad(q[3], q[2], q[1], q[0], Color("#7b45bd"))
	b.box(v(0.72, 0.05, 1.04), at(0, 0.42, 0), "signal")
	b.tube([v(-0.52, 0.94, 0.86), v(0.52, 0.94, 0.86), v(0.50, 0.90, -0.74), v(-0.50, 0.90, -0.74), v(-0.52, 0.94, 0.86)], [0.032, 0.032, 0.032, 0.032, 0.032], "signal", 8)
	b.mat = -1
	b.ring(0.25, 0.085, at(0, 0.3, 0.92, 0, 0, PI / 2), "black", 24, 10)
	b.rod(0.19, 0.19, 0.08, at(0, 0.3, 0.92, 0, 0, PI / 2), "metal")
	b.rod(0.035, 0.035, 0.5, at(0, 0.3, 0.92, 0, 0, PI / 2), "steel")
	for s: float in [-1.0, 1.0]:
		b.tube([v(0.23 * s, 0.3, 0.92), v(0.30 * s, 0.38, 0.45), v(0.33 * s, 0.40, -0.45), v(0.38 * s, 0.66, -1.05), v(0.38 * s, 0.70, -1.22)], [0.032, 0.032, 0.032, 0.032, 0.032], "steel", 8)
		b.limb(v(0.38 * s, 0.70, -1.18), v(0.38 * s, 0.735, -1.42), 0.047, 0.047, "black")
		b.tube([v(0.32 * s, 0.42, -0.40), v(0.36 * s, 0.03, -0.55), v(0.36 * s, 0.03, -0.30), v(0.32 * s, 0.42, -0.15)], [0.026, 0.026, 0.026, 0.026], "steel", 8)
	return b.node()


static func capsule() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.lathe([Vector2(0.24, -0.72), Vector2(0.30, -0.5), Vector2(0.42, -0.42), Vector2(0.44, 0.2), Vector2(0.38, 0.62), Vector2(0.24, 0.95), Vector2(0.08, 1.15), Vector2(0, 1.18)], Transform3D.IDENTITY, "white", 28)
	b.lathe([Vector2(0.445, 0.0), Vector2(0.455, 0.02), Vector2(0.45, 0.16), Vector2(0.44, 0.18)], Transform3D.IDENTITY, "signal", 28)
	b.lathe([Vector2(0.28, 0.88), Vector2(0.24, 0.97), Vector2(0.08, 1.17), Vector2(0, 1.2)], Transform3D.IDENTITY, "signal", 24)
	b.lathe([Vector2(0.20, -0.7), Vector2(0.31, -0.9), Vector2(0.29, -0.9), Vector2(0.17, -0.7)], Transform3D.IDENTITY, "steel", 20)
	b.ball(0.16, at(0, -0.78, 0), "warm", 1, true)
	b.ring(0.15, 0.03, at(0, 0.38, 0.41, PI / 2), "metal")
	b.rod(0.14, 0.14, 0.03, at(0, 0.38, 0.41, PI / 2), "ice", 10, true)
	for i in 3:
		var a := TAU * i / 3.0
		b.box(v(0.05, 0.55, 0.36), at(sin(a) * 0.55, -0.5, cos(a) * 0.55, 0, a), "signal", false, 0.024)
	return b.node()


static func rock(color: Variant) -> ArrayMesh:
	var b := MeshBuilder.new()
	b.mat = MeshBuilder.STONE
	b.rock(1.0, Transform3D.IDENTITY, color)
	return b.mesh()


static func cracker() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.mat = MeshBuilder.CLOTH
	b.rod(0.085, 0.085, 0.34, at(0, 0, 0), "red", 7)
	b.rod(0.088, 0.088, 0.07, at(0, 0.03, 0), "white", 7)
	b.tube([v(0, 0.16, 0), v(0.01, 0.24, 0), v(0.05, 0.31, 0.01)], [0.012, 0.010, 0.008], "cream", 6)
	b.ball(0.03, at(0.055, 0.33, 0.01), "warm", 1, true)
	return b.node(false)


# ---------- Hände und Werkzeug ----------

static func spoon() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.mat = MeshBuilder.PAINT          # Metall spiegelt nur den Nachthimmel und wirkt schwarz
	b.tube([v(0, -0.16, 0), v(0, 0.0, 0.004), v(0, 0.25, 0.012), v(0, 0.42, 0.0), v(0, 0.50, -0.004)], [0.026, 0.021, 0.014, 0.013, 0.02], "metal", 10)
	b.ball(0.15, at(0, 0.62, 0, 0, 0, 0, v(0.74, 1.12, 0.30)), "metal", 2)
	b.ball(0.128, at(0, 0.62, 0.021, 0, 0, 0, v(0.74, 1.12, 0.26)), "steel", 2)
	b.mat = -1
	return b.node(false)


static func spade() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.tube([v(0, -0.28, 0), v(0, 0.2, 0), v(0, 0.62, 0.0)], [0.03, 0.028, 0.03], "wood", 12)
	b.mat = MeshBuilder.PAINT
	b.tube([v(-0.11, -0.40, 0), v(-0.10, -0.33, 0), v(0, -0.27, 0), v(0.10, -0.33, 0), v(0.11, -0.40, 0)], [0.022, 0.022, 0.03, 0.022, 0.022], "signal", 10)
	b.limb(v(-0.125, -0.40, 0), v(0.125, -0.40, 0), 0.026, 0.026, "black")
	b.mat = -1
	b.lathe([Vector2(0.045, 0.50), Vector2(0.040, 0.66), Vector2(0.032, 0.72)], Transform3D.IDENTITY, "steel", 14)
	# gewölbtes Blatt mit Spitze
	var rows := [[0.62, 0.15], [0.66, 0.19], [0.90, 0.185], [1.02, 0.15], [1.10, 0.08], [1.14, 0.0]]
	for i in rows.size() - 1:
		for k in 6:
			var q: Array[Vector3] = []
			for o: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var r: Array = rows[i + int(o.y)]
				var x := -1.0 + (k + o.x) / 3.0
				q.append(v(x * r[1], r[0], 0.035 * (1.0 - x * x) * (1.0 if r[1] > 0.1 else 0.5) - 0.02))
			var c := "metal" if i < 3 else "white"
			b.mat = MeshBuilder.METAL
			b.quad(q[0], q[1], q[2], q[3], c)
			b.quad(q[3], q[2], q[1], q[0], "steel")
	b.box(v(0.32, 0.028, 0.055), at(0, 0.635, 0), "steel", false, 0.012)
	return b.node(false)


static func jackhammer() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.lathe([Vector2(0, -0.25), Vector2(0.09, -0.25), Vector2(0.12, -0.18), Vector2(0.13, 0.12), Vector2(0.11, 0.2), Vector2(0.075, 0.26), Vector2(0.07, 0.52), Vector2(0.09, 0.55), Vector2(0.09, 0.62), Vector2(0.05, 0.66)], Transform3D.IDENTITY, "signal", 20)
	for y: float in [-0.12, -0.04, 0.04]:
		b.ring(0.128, 0.012, at(0, y, 0), "dark", 20, 6)
	b.lathe([Vector2(0.045, 0.6), Vector2(0.04, 0.95), Vector2(0.03, 1.12), Vector2(0.0, 1.22)], Transform3D.IDENTITY, "metal", 12)
	b.rod(0.028, 0.028, 0.62, at(0, -0.2, 0, 0, 0, PI / 2), "steel")
	for s: float in [-1.0, 1.0]:
		b.limb(v(0.17 * s, -0.2, 0), v(0.32 * s, -0.2, 0), 0.042, 0.042, "black")
	b.tube([v(0.05, -0.24, -0.08), v(0.12, -0.42, -0.12), v(0.02, -0.7, -0.10)], [0.028, 0.028, 0.028], "black", 8)
	b.box(v(0.1, 0.05, 0.02), at(0, 0.36, 0.085), "yellow")
	return b.node(false)


## Rechte Hand im Handschuh um einen Stiel, der entlang y läuft. mirror = linke Hand
static func arm(mirror := false) -> MeshInstance3D:
	var b := MeshBuilder.new()
	var m := -1.0 if mirror else 1.0
	b.mat = MeshBuilder.CLOTH
	b.box(v(0.10, 0.19, 0.17), at(0.055 * m, 0.0, -0.045, 0, 0.2 * m, 0), "signal", false, 0.048)
	for i in 4:                        # Finger, die sich um den Stiel legen
		var y := 0.075 - i * 0.05
		var r := 0.028 - 0.002 * absf(i - 1.2)
		b.tube([v(0.055 * m, y, 0.03), v(0.03 * m, y + 0.004, 0.075), v(-0.03 * m, y + 0.004, 0.075), v(-0.058 * m, y, 0.03)], [r, r, r * 0.96, r * 0.8], "signal", 10)
	b.tube([v(0.05 * m, 0.03, -0.10), v(0.0, 0.085, -0.085), v(-0.045 * m, 0.10, -0.03)], [0.034, 0.030, 0.026], "signal", 10)
	# Bündchen und Ärmel nach unten hinten
	var w := v(0.10 * m, -0.05, -0.13)
	var e := v(0.27 * m, -0.44, -0.55)
	b.limb(v(0.06 * m, 0.0, -0.07), w, 0.075, 0.066, "signal")
	b.tube([w.lerp(e, 0.02), w.lerp(e, 0.05), w.lerp(e, 0.16), w.lerp(e, 0.19)], [0.066, 0.083, 0.086, 0.074], Color("#8747cf"), 16)
	b.tube([w.lerp(e, 0.15), w.lerp(e, 0.45), w.lerp(e, 0.75), e], [0.076, 0.094, 0.102, 0.115], "dark", 16)
	return b.node(false)


# ---------- Figuren ----------

static func thief(with_spoon := true) -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.mat = MeshBuilder.CLOTH
	# Pullover mit Streifen
	var rows := 7
	for i in rows:
		var y0 := 0.42 + i * 0.125
		var r := func(y: float) -> float: return 0.50 * sqrt(maxf(0.05, 1.0 - pow((y - 0.80) / 0.62, 2.0)))
		b.lathe([Vector2(r.call(y0), y0), Vector2(r.call(y0 + 0.0625) + 0.008, y0 + 0.0625), Vector2(r.call(y0 + 0.125), y0 + 0.125)], at(0, 0, 0, 0, 0, 0, v(1, 1, 0.92)), "dark" if i % 2 == 0 else Color("#e4dff0"), 28)
	b.lathe([Vector2(0.0, 0.2), Vector2(0.34, 0.24), Vector2(0.43, 0.42)], at(0, 0, 0, 0, 0, 0, v(1, 1, 0.92)), "ink", 24)
	for s: float in [-1.0, 1.0]:       # Beine und Schuhe
		b.limb(v(0.2 * s, 0.35, 0), v(0.22 * s, 0.12, 0.02), 0.17, 0.13, "ink")
		b.mat = MeshBuilder.RUBBER
		b.ball(0.17, at(0.23 * s, 0.07, 0.10, 0, 0, 0, v(0.95, 0.62, 1.45)), "black")
		b.box(v(0.30, 0.06, 0.48), at(0.23 * s, 0.0, 0.10), "white", false, 0.028)
		b.mat = MeshBuilder.CLOTH
	# Kopf mit Maske
	b.mat = MeshBuilder.SKIN
	b.ball(0.56, at(0, 1.66, 0, 0, 0, 0, v(1.04, 0.96, 0.98)), "skin", 2)
	b.mat = MeshBuilder.CLOTH
	b.ball(0.572, at(0, 1.66, 0, 0, 0, 0, v(1.04, 0.96, 0.98)), "ink", 2, false, 0.36, -0.10)
	b.mat = MeshBuilder.PAINT
	for s: float in [-1.0, 1.0]:
		b.ball(0.145, at(0.205 * s, 1.735, 0.475, 0, 0, 0, v(1, 1.08, 0.6)), "white", 2)
		b.ball(0.072, at(0.19 * s, 1.735, 0.555, 0, 0, 0, v(1, 1.1, 0.4)), "black", 2)
		b.ball(0.024, at(0.19 * s + 0.025, 1.77, 0.588), "white", 1, true)
	b.mat = MeshBuilder.SKIN
	b.ball(0.075, at(0, 1.60, 0.56), Color("#e09a7c"))
	b.mat = MeshBuilder.CLOTH
	b.tube([v(-0.16, 1.455, 0.50), v(-0.06, 1.41, 0.535), v(0.06, 1.41, 0.535), v(0.17, 1.47, 0.49)], [0.014, 0.018, 0.018, 0.012], Color("#6d3a34"), 8)
	# Mütze
	b.lathe([Vector2(0.575, 1.84), Vector2(0.60, 1.86), Vector2(0.60, 1.98), Vector2(0.575, 2.0)], at(0, 0, 0, 0, 0, 0, v(1.02, 1, 0.97)), Color("#8747cf"), 32)
	b.lathe([Vector2(0.565, 1.98), Vector2(0.54, 2.10), Vector2(0.43, 2.27), Vector2(0.24, 2.38), Vector2(0, 2.42)], at(0, 0, 0, 0, 0, 0, v(1.02, 1, 0.97)), "signal", 32)
	b.ball(0.13, at(0, 2.46, 0), "white", 2)
	# Rucksack
	b.mat = MeshBuilder.CLOTH
	b.box(v(0.74, 0.80, 0.40), at(0, 0.92, -0.58), "sack", false, 0.15)
	b.box(v(0.56, 0.32, 0.16), at(0, 0.74, -0.80), Color("#8d673c"), false, 0.07)
	b.mat = -1
	b.tube([v(-0.40, 1.42, -0.62), v(0.40, 1.42, -0.62)], [0.11, 0.11], "signal", 14)
	for s: float in [-1.0, 1.0]:
		b.tube([v(0.27 * s, 1.24, -0.42), v(0.32 * s, 1.25, 0.05), v(0.31 * s, 1.0, 0.36), v(0.33 * s, 0.7, 0.30)], [0.035, 0.035, 0.035, 0.03], "wood", 8)
	b.mat = MeshBuilder.CLOTH          # Arme
	b.tube([v(-0.38, 1.12, 0.04), v(-0.62, 0.92, 0.10), v(-0.68, 0.70, 0.20)], [0.13, 0.115, 0.095], "dark", 14)
	b.ball(0.135, at(-0.69, 0.62, 0.23), "signal")
	b.tube([v(0.38, 1.12, 0.06), v(0.68, 1.05, 0.18), v(0.88, 1.24, 0.24)], [0.13, 0.115, 0.095], "dark", 14)
	b.ball(0.145, at(0.93, 1.30, 0.25), "signal")
	b.mat = -1
	if with_spoon:
		b.tube([v(0.82, 0.96, 0.25), v(1.0, 1.42, 0.25), v(1.28, 2.05, 0.25)], [0.045, 0.036, 0.034], "metal", 10)
		b.ball(0.30, at(1.40, 2.32, 0.25, 0, 0, -0.42, v(0.76, 1.12, 0.32)), "metal", 2)
		b.rock(0.17, at(1.40, 2.34, 0.34, 0, 0, -0.42, v(1, 1.2, 0.7)), "soil")
	return b.node()


## Grabroboter: rundes Gesicht, Ketten und zwei Schaufeln
static func robot(big := false) -> ArrayMesh:
	var b := MeshBuilder.new()
	for s: float in [-1.0, 1.0]:
		b.mat = MeshBuilder.RUBBER
		b.box(v(0.2, 0.34, 0.86), at(0.42 * s, 0.17, 0), "black", false, 0.15)
		b.mat = -1
		for z: float in [-0.25, 0.0, 0.25]:
			b.rod(0.10, 0.10, 0.05, at(0.53 * s, 0.17, z, 0, 0, PI / 2), "steel")
	b.box(v(0.72, 0.46, 0.76), at(0, 0.50, -0.02), "yellow" if big else "signal", false, 0.14)
	b.box(v(0.74, 0.06, 0.78), at(0, 0.44, -0.02), "dark")
	b.rod(0.12, 0.12, 0.1, at(0, 0.76, 0), "steel")
	b.box(v(0.56, 0.36, 0.42), at(0, 0.96, 0.02), "white", false, 0.13)
	b.mat = MeshBuilder.PAINT
	b.box(v(0.46, 0.24, 0.06), at(0, 0.97, 0.22), "ink", false, 0.028)
	b.mat = -1
	for s: float in [-1.0, 1.0]:
		b.ball(0.05, at(0.11 * s, 0.98, 0.252, 0, 0, 0, v(1, 1.3, 0.4)), "green", 1, true)
	b.tube([v(0.16, 1.12, -0.05), v(0.17, 1.30, -0.06)], [0.014, 0.010], "metal", 6)
	b.ball(0.035, at(0.17, 1.33, -0.06), "signal", 1, true)
	return b.mesh()


## Greifarm mit Schaufel, dreht sich um den Ursprung
static func robot_arm() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.ball(0.09, at(0, 0, 0), "steel")
	b.limb(v(0, 0, 0), v(0, 0.10, 0.32), 0.055, 0.045, "steel")
	b.ball(0.065, at(0, 0.10, 0.32), "dark")
	b.limb(v(0, 0.10, 0.32), v(0, -0.22, 0.52), 0.045, 0.035, "steel")
	b.mat = MeshBuilder.METAL
	b.box(v(0.30, 0.05, 0.20), at(0, -0.30, 0.56, 0.5), "metal", false, 0.02)
	b.box(v(0.30, 0.18, 0.04), at(0, -0.24, 0.47, 0.3), "metal", false, 0.018)
	for x: float in [-0.10, 0.0, 0.10]:
		b.box(v(0.035, 0.03, 0.10), at(x, -0.355, 0.67, 0.7), "steel", false, 0.012)
	return b.mesh()


static func hook() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.ring(0.24, 0.05, at(0, 0, 0, PI / 2), "signal", 9, 4, true)
	return b.node(false)


static func winch() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.box(v(1.15, 1.0, 0.85), at(0, 0.2, 0), "dark", false, 0.08)
	b.mat = MeshBuilder.METAL
	b.rod(0.24, 0.24, 0.9, at(0, 1.05, 0, 0, 0, PI / 2), "steel", 10)
	for k in 9:
		b.ring(0.27, 0.036, at(-0.34 + k * 0.085, 1.05, 0, 0, 0, PI / 2), "signal", 18, 6)
	for s: float in [-1.0, 1.0]:
		b.rod(0.42, 0.42, 0.07, at(s * 0.45, 1.05, 0, 0, 0, PI / 2), "signal", 10)
		b.box(v(0.10, 0.75, 0.5), at(s * 0.54, 0.85, 0), "steel", false, 0.03)
	return b.node()


static func winch_handle() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.rod(0.045, 0.045, 0.5, at(0.1, 0, 0, 0, 0, PI / 2), "metal", 6)
	b.limb(v(0.35, 0, 0), v(0.35, 0.46, 0), 0.05, 0.04, "metal")
	b.limb(v(0.38, 0.46, 0), v(0.64, 0.46, 0), 0.055, 0.055, "wood")
	return b.node(false)
