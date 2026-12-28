class_name Models
extends RefCounted
## Alle Figuren und Dinge, aus einfachen Formen zusammengesetzt.

static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


static func at(x: float, y: float, z: float, rx := 0.0, ry := 0.0, rz := 0.0, s := Vector3.ONE) -> Transform3D:
	return MeshBuilder.at(Vector3(x, y, z), Vector3(rx, ry, rz), s)


static func tree(big := true) -> ArrayMesh:
	var b := MeshBuilder.new()
	b.rod(0.2, 0.14, 1.2, at(0, 0.5, 0), "wood", 6)
	b.ball(0.95, at(0, 1.9, 0), "leaf")
	b.ball(0.62, at(0.6, 1.55, 0.25), "leaf2")
	b.ball(0.55, at(-0.55, 1.6, 0.2), "leaf2")
	if big:
		b.ball(0.5, at(0.1, 2.7, -0.1), "leaf2")
	return b.mesh()


static func flower(color: String) -> ArrayMesh:
	var b := MeshBuilder.new()
	b.rod(0.02, 0.015, 0.26, at(0, 0.1, 0), "leaf", 4)
	b.rock(0.085, at(0, 0.28, 0), color)
	return b.mesh()


static func small_house(wall: String, roof: String) -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(v(2.6, 2.4, 2.2), at(0, 0.8, 0), wall)
	b.rod(2.2, 0.0, 1.4, at(0, 2.7, 0, 0, PI / 4), roof, 4)
	b.box(v(0.6, 1.1, 0.1), at(-0.5, 0.75, 1.12), "wood")
	b.box(v(0.65, 0.55, 0.1), at(0.6, 1.2, 1.12), "warm", true)
	return b.mesh()


static func garden_house() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.box(v(4.0, 0.3, 3.4), at(0, 0.05, 0), "stone")
	b.box(v(3.7, 2.7, 3.1), at(0, 1.5, 0), "cream")
	b.rod(3.15, 0.0, 1.8, at(0, 3.7, 0, 0, PI / 4), "brick", 4)
	b.box(v(0.5, 1.2, 0.5), at(1.0, 4.0, -0.5), "stone")
	b.box(v(0.95, 1.8, 0.12), at(-0.95, 1.1, 1.58), "wood")
	b.rock(0.07, at(-0.65, 1.1, 1.68), "warm")
	b.box(v(1.35, 1.15, 0.1), at(0.8, 1.75, 1.57), "signal")
	b.box(v(1.15, 0.95, 0.1), at(0.8, 1.75, 1.60), "warm", true)
	b.box(v(1.4, 0.22, 0.35), at(0.8, 1.05, 1.72), "wood")
	for i in 4:
		b.rock(0.12, at(0.35 + i * 0.3, 1.25, 1.75), "red" if i % 2 else "signal")
	b.box(v(0.9, 0.8, 0.1), at(-0.9, 1.8, -1.57), "warm", true)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.ring(0.22, 0.05, at(sx * 1.95, 0.55, sz * 1.65, PI / 2, sx * sz * -PI / 4), "metal", 8, 4)
	return b.node()


## Herr Krause, wohnt im Gartenhaus
static func krause() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.ball(0.3, at(0, 0, 0), "skin")
	b.ball(0.31, at(0, 0.02, -0.03), "white", 1, false, 1.0, 0.45)
	b.box(v(0.3, 0.07, 0.08), at(0, -0.09, 0.28), "white")
	b.rock(0.06, at(0, -0.01, 0.31), "clay")
	for s: float in [-1.0, 1.0]:
		b.rock(0.035, at(0.11 * s, 0.06, 0.27), "black")
	b.box(v(0.5, 0.3, 0.3), at(0, -0.42, -0.02), "steel")
	return b.node(false)


static func fence() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(v(0.2, 1.1, 0.1), at(0, 0.3, 0), "cream")
	b.rod(0.14, 0.0, 0.18, at(0, 0.92, 0, 0, PI / 4), "cream", 4)
	b.box(v(0.8, 0.12, 0.07), at(0.38, 0.55, 0), "cream")
	return b.mesh()


static func lantern() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.rod(0.07, 0.05, 2.4, at(0, 1.1, 0), "steel", 6)
	b.box(v(0.34, 0.4, 0.34), at(0, 2.5, 0), "warm", true)
	b.rod(0.36, 0.0, 0.28, at(0, 2.84, 0), "signal", 6)
	return b.node()


static func hq() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.rod(2.3, 2.15, 1.6, at(0, 0.2, 0), "dark", 14)
	b.rod(2.35, 2.35, 0.22, at(0, 1.05, 0), "signal", 14)
	b.ball(2.0, at(0, 1.1, 0), "cream", 2, false, 1.0, 0.0)
	# Laden: Fenster vorn
	b.box(v(1.7, 1.0, 0.4), at(0, 1.45, 1.95), "signal")
	b.box(v(1.45, 0.78, 0.4), at(0, 1.45, 2.0), "ink")
	b.box(v(1.45, 0.1, 0.5), at(0, 1.02, 2.15), "wood")
	b.box(v(1.2, 0.09, 0.06), at(0, 1.78, 2.2), "warm", true)
	# Startrohr
	b.rod(0.62, 0.55, 2.3, at(-0.5, 2.7, -0.6), "steel", 10)
	b.rod(0.72, 0.72, 0.25, at(-0.5, 3.8, -0.6), "signal", 10)
	b.rod(0.05, 0.04, 2.0, at(1.0, 3.2, -0.4), "metal", 5)
	b.rock(0.16, at(1.0, 4.25, -0.4), "signal", true)
	return b.node()


## Einwurf links (Beute) und rechts (Einbau)
static func hatch(loot: bool) -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.box(v(1.15, 1.5, 0.9), at(0, 0.55, 0), "dark")
	b.rod(0.75, 0.42, 0.55, at(0, 1.5, 0, 0, PI / 4), "signal", 4)
	b.box(v(0.62, 0.05, 0.62), at(0, 1.7, 0), "ink")
	if loot:
		b.rod(0.26, 0.26, 0.08, at(0, 0.75, 0.47, PI / 2), "warm", 10)
		b.rod(0.17, 0.17, 0.1, at(0, 0.75, 0.48, PI / 2), "clay", 10)
	else:
		for r in 3:
			for q in 2:
				b.box(v(0.27, 0.14, 0.07), at(q * 0.3 - 0.15 + (r % 2) * 0.08 - 0.04, 0.58 + r * 0.17, 0.47), "brick" if (r + q) % 2 else "clay")
	return b.node()


static func lever() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.rod(0.4, 0.3, 1.1, at(0, 0.35, 0), "dark", 8)
	b.rod(0.36, 0.36, 0.12, at(0, 0.93, 0), "steel", 8)
	b.rod(0.24, 0.2, 0.2, at(0, 1.06, 0), "red", 10)
	return b.node()


static func press() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.box(v(2.2, 0.9, 1.5), at(0, 0.35, 0), "steel")
	b.box(v(2.3, 0.16, 1.6), at(0, 0.86, 0), "signal")
	b.rod(0.95, 0.5, 0.8, at(-0.6, 1.9, 0, PI, PI / 4), "dark", 4)
	b.box(v(0.22, 1.5, 0.22), at(0.25, 1.5, -0.5), "dark")
	b.box(v(0.22, 1.5, 0.22), at(1.0, 1.5, -0.5), "dark")
	b.box(v(1.0, 0.3, 0.4), at(0.62, 2.25, -0.35), "dark")
	return b.node()


static func brick() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(v(0.42, 0.2, 0.24), at(0, 0, 0), "brick")
	return b.mesh()


static func barrow() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.box(v(0.95, 0.1, 1.35), at(0, 0.5, 0), "signal")
	b.box(v(0.1, 0.45, 1.45), at(0.5, 0.72, 0, 0, 0, -0.25), "signal")
	b.box(v(0.1, 0.45, 1.45), at(-0.5, 0.72, 0, 0, 0, 0.25), "signal")
	b.box(v(1.05, 0.45, 0.1), at(0, 0.72, 0.72, 0.25), "signal")
	b.box(v(1.05, 0.45, 0.1), at(0, 0.72, -0.72, -0.25), "signal")
	b.rod(0.32, 0.32, 0.18, at(0, 0.3, 0.78, 0, 0, PI / 2), "black", 9)
	b.rod(0.12, 0.12, 0.22, at(0, 0.3, 0.78, 0, 0, PI / 2), "metal", 8)
	for s: float in [-1.0, 1.0]:
		b.rod(0.045, 0.045, 1.1, at(0.38 * s, 0.6, -1.0, PI / 2 - 0.12), "wood", 5)
		b.rod(0.05, 0.05, 0.55, at(0.36 * s, 0.25, -0.45), "steel", 5)
	return b.node()


static func capsule() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.rod(0.42, 0.42, 1.0, at(0, 0, 0), "white", 9)
	b.rod(0.44, 0.44, 0.2, at(0, 0.12, 0), "signal", 9)
	b.rod(0.42, 0.0, 0.65, at(0, 0.82, 0), "signal", 9)
	b.rod(0.3, 0.42, 0.2, at(0, -0.6, 0), "dark", 9)
	b.rock(0.17, at(0, 0.3, 0.36), "ice", true)
	for i in 3:
		var a := TAU * i / 3.0
		b.box(v(0.07, 0.5, 0.42), at(sin(a) * 0.5, -0.45, cos(a) * 0.5, 0, a), "signal")
	return b.node()


static func rock(color: Variant) -> ArrayMesh:
	var b := MeshBuilder.new()
	b.rock(1.0, Transform3D.IDENTITY, color)
	return b.mesh()


static func cracker() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.rod(0.09, 0.09, 0.34, at(0, 0, 0), "red", 7)
	b.rod(0.095, 0.095, 0.06, at(0, 0.05, 0), "white", 7)
	b.rod(0.012, 0.012, 0.16, at(0.02, 0.24, 0, 0, 0, -0.3), "cream", 4)
	b.rock(0.035, at(0.05, 0.33, 0), "warm", true)
	return b.node(false)


static func spoon() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.rod(0.028, 0.02, 0.62, at(0, 0.18, 0), "metal", 6)
	b.ball(0.15, at(0, 0.6, 0, 0, 0, 0, v(0.8, 1.15, 0.36)), "metal")
	b.ball(0.115, at(0, 0.6, 0.026, 0, 0, 0, v(0.8, 1.15, 0.36)), "steel")
	return b.node(false)


static func spade() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.rod(0.035, 0.035, 0.95, at(0, 0.2, 0), "wood", 6)
	b.box(v(0.2, 0.05, 0.05), at(0, -0.28, 0), "signal")
	b.box(v(0.34, 0.36, 0.035), at(0, 0.82, 0), "metal")
	b.rod(0.24, 0.0, 0.2, at(0, 1.1, 0, 0, PI / 4, 0, v(1, 1, 0.1)), "metal", 4)
	b.box(v(0.36, 0.05, 0.06), at(0, 0.64, 0), "signal")
	return b.node(false)


static func arm() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.ball(0.13, at(0, 0, 0), "signal")
	b.rod(0.13, 0.095, 0.75, at(0.03, -0.44, 0.02, 0, 0, 0.06), "dark", 7)
	b.rod(0.12, 0.12, 0.07, at(0.0, -0.11, 0), "signal", 7)
	return b.node(false)


static func thief(with_spoon := true) -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.ball(0.55, at(0, 0.85, 0, 0, 0, 0, v(1, 1.15, 0.95)), "dark", 2)
	b.rod(0.57, 0.57, 0.14, at(0, 0.72, 0), "signal", 12)
	b.ball(0.6, at(0, 1.65, 0), "cream", 2)
	b.ball(0.615, at(0, 1.65, 0.0), "black", 2, false, 0.32, -0.14)
	for s: float in [-1.0, 1.0]:
		b.ball(0.13, at(0.22 * s, 1.71, 0.53), "white")
		b.rock(0.055, at(0.21 * s, 1.70, 0.65), "black")
		b.box(v(0.32, 0.22, 0.48), at(0.26 * s, 0.12, 0.08), "black")
	b.box(v(0.22, 0.05, 0.05), at(0, 1.38, 0.54), "black")
	b.ball(0.64, at(0, 1.66, 0), "signal", 2, false, 1.0, 0.52)
	b.ring(0.55, 0.08, at(0, 2.0, 0), "signal", 12, 5)
	b.ball(0.13, at(0, 2.36, 0), "white")
	b.box(v(0.75, 0.75, 0.4), at(0, 0.98, -0.6), "wood")
	b.rod(0.13, 0.13, 0.55, at(-0.66, 0.95, 0.05, 0, 0, -0.65), "dark", 7)
	b.ball(0.16, at(-0.86, 0.7, 0.05), "signal")
	b.rod(0.13, 0.13, 0.55, at(0.64, 1.08, 0.15, 0, 0, 1.0), "dark", 7)
	b.ball(0.17, at(0.9, 1.22, 0.2), "signal")
	if with_spoon:
		b.rod(0.05, 0.04, 1.2, at(1.05, 1.55, 0.25, 0, 0, -0.4), "metal", 6)
		b.ball(0.3, at(1.42, 2.4, 0.25, 0, 0, -0.4, v(0.8, 1.15, 0.36)), "metal")
		b.rock(0.18, at(1.42, 2.42, 0.34, 0, 0, -0.4), "soil")
	return b.node()


static func robot() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(v(0.8, 0.7, 0.7), at(0, 0.7, 0), "steel")
	b.box(v(0.6, 0.4, 0.5), at(0, 1.3, 0), "signal")
	b.box(v(0.4, 0.14, 0.05), at(0, 1.32, 0.26), "warm", true)
	for s: float in [-1.0, 1.0]:
		b.rod(0.22, 0.22, 0.16, at(0.45 * s, 0.24, 0, 0, 0, PI / 2), "black", 8)
	return b.mesh()


static func hook() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.ring(0.26, 0.07, at(0, 0, 0, PI / 2), "signal", 9, 4, true)
	return b.node(false)


static func winch() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.box(v(1.1, 1.0, 0.8), at(0, 0.4, 0), "dark")
	b.rod(0.34, 0.34, 0.9, at(0, 1.05, 0, 0, 0, PI / 2), "signal", 10)
	b.box(v(0.15, 0.7, 0.9), at(0.5, 0.85, 0), "steel")
	b.box(v(0.15, 0.7, 0.9), at(-0.5, 0.85, 0), "steel")
	return b.node()


static func winch_handle() -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.rod(0.05, 0.05, 0.5, at(0.1, 0, 0, 0, 0, PI / 2), "metal", 6)
	b.box(v(0.07, 0.55, 0.1), at(0.35, 0.22, 0), "metal")
	b.rod(0.06, 0.06, 0.32, at(0.5, 0.46, 0, 0, 0, PI / 2), "wood", 6)
	return b.node(false)
