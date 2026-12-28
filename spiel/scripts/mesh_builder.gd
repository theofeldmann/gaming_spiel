class_name MeshBuilder
extends RefCounted
## Baut runde, weich schattierte Formen. Alle Modelle des Spiels entstehen hier im Code.
## Jeder Punkt merkt sich in UV2.x, woraus er ist (siehe shaders/surface.gdshader).

const PAINT := 0
const METAL := 1
const WOOD := 2
const STONE := 3
const CLOTH := 4
const RUBBER := 5
const LEAF := 6
const LIGHT := 7
const GLASS := 8
const SKIN := 9
const BELT := 10
const C := {
	"signal": Color("#8a48dc"), "ink": Color("#12131b"), "white": Color("#dcdde2"), "black": Color("#15161a"), "dark": Color("#2b2e3a"),
	"cream": Color("#ddd2c4"), "wood": Color("#8f5c39"), "leaf": Color("#1f6b45"), "leaf2": Color("#3b8f4a"), "metal": Color("#c6cad2"),
	"steel": Color("#777d8a"), "stone": Color("#8b8e98"), "gravel": Color("#a5a6ac"), "concrete": Color("#c0c1c6"), "brick": Color("#bf4f3a"), "clay": Color("#c8733f"), "soil": Color("#75452c"),
	"land": Color("#3ecf6a"), "ice": Color("#bfe8ff"), "glass": Color("#3f8fa8"), "warm": Color("#ffb84d"), "skin": Color("#e3b48c"),
	"sack": Color("#a87f4f"), "red": Color("#d83c3c"), "yellow": Color("#e9a52b"), "green": Color("#46d07f"),
}
const AUTO := {"metal": METAL, "steel": METAL, "wood": WOOD, "stone": STONE, "gravel": STONE, "concrete": STONE, "brick": STONE, "clay": STONE, "soil": STONE,
	"leaf": LEAF, "leaf2": LEAF, "glass": GLASS, "black": RUBBER, "skin": SKIN, "sack": CLOTH}
static var _mat: ShaderMaterial

var mat := -1                          # -1: passend zur Farbe
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _id := PackedVector2Array()
var _col := Color.WHITE
var _m := Vector2.ZERO


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/surface.gdshader")
		_mat.set_shader_parameter("t_wear", load("res://textures/wear.png"))
		_mat.set_shader_parameter("t_rock", load("res://textures/stone.png"))
	return _mat


static func col(c: Variant) -> Color:
	return c if c is Color else C[c]


func _use(color: Variant, glow: bool) -> void:
	_col = col(color)
	var k: int = LIGHT if glow else (mat if mat >= 0 else (AUTO.get(color, PAINT) if color is String else PAINT))
	_m = Vector2(k, 0)


## Dreieck gegen den Uhrzeigersinn, mit eigener Richtung je Ecke
func _t(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void:
	_v.append(a)
	_v.append(c)
	_v.append(b)
	_n.append(na)
	_n.append(nc)
	_n.append(nb)
	_uv.append(ua)
	_uv.append(uc)
	_uv.append(ub)
	for i in 3:
		_c.append(_col)
		_id.append(_m)


## a, b, c gegen den Uhrzeigersinn von außen gesehen, flach schattiert
func tri(a: Vector3, b: Vector3, c: Vector3, color: Variant, glow := false) -> void:
	_use(color, glow)
	var n := (b - a).cross(c - a).normalized()
	_t(a, b, c, n, n, n, Vector2(a.x + a.z, a.y), Vector2(b.x + b.z, b.y), Vector2(c.x + c.z, c.y))


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Variant, glow := false) -> void:
	tri(a, b, c, color, glow)
	tri(a, c, d, color, glow)


static func at(pos: Vector3, rot := Vector3.ZERO, scale := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot).scaled_local(scale), pos)


static func _nb(xf: Transform3D) -> Basis:
	return xf.basis.inverse().transposed()


## Kasten mit abgerundeten Kanten
func box(size: Vector3, xf: Transform3D, color: Variant, glow := false, bevel := -1.0) -> void:
	_use(color, glow)
	var h := size * 0.5
	var small := minf(size.x, minf(size.y, size.z))
	var r := minf(small * 0.49, 0.045 if bevel < 0.0 else bevel)
	if bevel < 0.0:
		r = minf(r, small * 0.3)
	var nb := _nb(xf)
	var axes := [[0, 1, 2], [1, 2, 0], [2, 0, 1]]
	var steps := 5 if r > 0.055 else 3   # große Rundungen bekommen mehr Stufen
	for a: Array in axes:
		for s: float in [1.0, -1.0]:
			var pts: Array[Vector3] = []
			var ns: Array[Vector3] = []
			var us: Array[Vector2] = []
			var along: bool = size[a[2]] >= size[a[1]]
			for j in steps + 1:
				for i in steps + 1:
					var p := Vector3.ZERO
					p[a[0]] = h[a[0]] * s
					p[a[1]] = _lane(i, steps, h[a[1]], r) * s
					p[a[2]] = _lane(j, steps, h[a[2]], r)
					var q := Vector3(clampf(p.x, r - h.x, h.x - r), clampf(p.y, r - h.y, h.y - r), clampf(p.z, r - h.z, h.z - r))
					var n := (p - q).normalized()
					pts.append(xf * (q + n * r))
					ns.append((nb * n).normalized())
					us.append(Vector2(p[a[1]], p[a[2]]) if along else Vector2(p[a[2]], p[a[1]]))
			for j in steps:
				for i in steps:
					var k := j * (steps + 1) + i
					_t(pts[k], pts[k + 1], pts[k + steps + 2], ns[k], ns[k + 1], ns[k + steps + 2], us[k], us[k + 1], us[k + steps + 2])
					_t(pts[k], pts[k + steps + 2], pts[k + steps + 1], ns[k], ns[k + steps + 2], ns[k + steps + 1], us[k], us[k + steps + 2], us[k + steps + 1])


static func _lane(i: int, steps: int, h: float, r: float) -> float:
	if steps == 3:
		return [-h, r - h, h - r, h][i]
	return [-h, -h + r * 0.45, r - h, h - r, h - r * 0.45, h][i]


## Drehkörper um die y-Achse. profile: Punkte (Radius, Höhe) von unten nach oben.
## Knicke über etwa 35 Grad bleiben als Kante sichtbar, alles andere wird rund.
func lathe(profile: Array, xf: Transform3D, color: Variant, seg := 20, glow := false) -> void:
	_use(color, glow)
	var nb := _nb(xf)
	var k := profile.size()
	var dirs: Array[Vector2] = []
	for i in k - 1:
		var d: Vector2 = profile[i + 1] - profile[i]
		dirs.append(Vector2(d.y, -d.x).normalized())
	var y := 0.0
	for i in k - 1:
		var p0: Vector2 = profile[i]
		var p1: Vector2 = profile[i + 1]
		var n0 := dirs[i]
		var n1 := dirs[i]
		if i > 0 and dirs[i - 1].dot(dirs[i]) > 0.7:
			n0 = (dirs[i - 1] + dirs[i]).normalized()
		if i < k - 2 and dirs[i + 1].dot(dirs[i]) > 0.7:
			n1 = (dirs[i + 1] + dirs[i]).normalized()
		var y1 := y + p0.distance_to(p1)
		for s in seg:
			var a := TAU * s / seg
			var b := TAU * (s + 1) / seg
			var da := Vector3(sin(a), 0, cos(a))
			var db := Vector3(sin(b), 0, cos(b))
			var up := Vector3.UP
			var a0 := xf * (da * p0.x + up * p0.y)
			var b0 := xf * (db * p0.x + up * p0.y)
			var a1 := xf * (da * p1.x + up * p1.y)
			var b1 := xf * (db * p1.x + up * p1.y)
			var na0 := (nb * (da * n0.x + up * n0.y)).normalized()
			var nb0 := (nb * (db * n0.x + up * n0.y)).normalized()
			var na1 := (nb * (da * n1.x + up * n1.y)).normalized()
			var nb1 := (nb * (db * n1.x + up * n1.y)).normalized()
			var u := maxf(p0.x, p1.x)
			if p0.x > 0.0001:
				_t(a0, b0, b1, na0, nb0, nb1, Vector2(a * u, y), Vector2(b * u, y), Vector2(b * u, y1))
			if p1.x > 0.0001:
				_t(a0, b1, a1, na0, nb1, na1, Vector2(a * u, y), Vector2(b * u, y1), Vector2(a * u, y1))
		y = y1


## Säule oder Kegel, steht auf der y-Achse, Mitte im Ursprung. Bis 5 Ecken bleibt sie kantig (Dächer).
func rod(r0: float, r1: float, h: float, xf: Transform3D, color: Variant, seg := 8, glow := false) -> void:
	if seg <= 5 and maxf(r0, r1) > 0.12:
		_use(color, glow)
		var c := _col
		for k in seg:
			var a := TAU * k / seg
			var b := TAU * (k + 1) / seg
			var p0 := Vector3(sin(a) * r0, -h / 2, cos(a) * r0)
			var p1 := Vector3(sin(b) * r0, -h / 2, cos(b) * r0)
			var q0 := Vector3(sin(a) * r1, h / 2, cos(a) * r1)
			var q1 := Vector3(sin(b) * r1, h / 2, cos(b) * r1)
			var keep: Variant = color
			if r0 > 0.0:
				tri(xf * p0, xf * p1, xf * q1, keep, glow)
				tri(xf * p1, xf * p0, xf * Vector3(0, -h / 2, 0), keep, glow)
			if r1 > 0.0:
				tri(xf * p0, xf * q1, xf * q0, keep, glow)
				tri(xf * q0, xf * q1, xf * Vector3(0, h / 2, 0), keep, glow)
		_col = c
		return
	var big := maxf(r0, r1)
	var n := 8 if big < 0.05 else (14 if big < 0.3 else (22 if big < 1.0 else 40))
	var e := minf(minf(big * 0.18, h * 0.2), 0.05)
	var p: Array = [Vector2(0, -h / 2)]
	if r0 > e:
		p.append(Vector2(r0 - e, -h / 2))
		p.append(Vector2(r0 - e * 0.3, -h / 2 + e * 0.3))
	p.append(Vector2(r0, -h / 2 + (e if r0 > e else 0.0)))
	p.append(Vector2(r1, h / 2 - (e if r1 > e else 0.0)))
	if r1 > e:
		p.append(Vector2(r1 - e * 0.3, h / 2 - e * 0.3))
		p.append(Vector2(r1 - e, h / 2))
	if r1 > 0.0:
		p.append(Vector2(0, h / 2))
	lathe(p, xf, color, n, glow)


func ball(r: float, xf: Transform3D, color: Variant, detail := 1, glow := false, top := 1.0, bottom := -1.0) -> void:
	_use(color, glow)
	var nb := _nb(xf)
	var seg := 10 if r < 0.08 else (18 if detail <= 1 else 32)
	var rows := maxi(3, roundi((6 if r < 0.08 else (12 if detail <= 1 else 20)) * (asin(top) - asin(bottom)) / PI))
	var pt: Array[Vector3] = []
	var ns: Array[Vector3] = []
	var us: Array[Vector2] = []
	for j in rows + 1:
		var th := lerpf(asin(bottom), asin(top), float(j) / rows)
		for k in seg + 1:
			var a := TAU * k / seg
			var d := Vector3(sin(a) * cos(th), sin(th), cos(a) * cos(th))
			pt.append(xf * (d * r))
			ns.append((nb * d).normalized())
			us.append(Vector2(a * r, th * r))
	for j in rows:
		for k in seg:
			var i := j * (seg + 1) + k
			var o := i + seg + 1
			if j > 0 or bottom > -0.999:
				_t(pt[i], pt[i + 1], pt[o + 1], ns[i], ns[i + 1], ns[o + 1], us[i], us[i + 1], us[o + 1])
			if j < rows - 1 or top < 0.999:
				_t(pt[i], pt[o + 1], pt[o], ns[i], ns[o + 1], ns[o], us[i], us[o + 1], us[o])


## Unregelmäßiger Brocken mit gebrochenen Flächen
func rock(r: float, xf: Transform3D, color: Variant, glow := false, bumpy := 0.24) -> void:
	_use(color, glow)
	var g := 1.618
	var p: Array[Vector3] = [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g),
		Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]
	var seed := xf.origin.dot(Vector3(3.1, 5.7, 1.9)) + r * 7.0
	var bend := func(d: Vector3) -> Vector3:
		d = d.normalized()
		var s := sin(d.x * 4.1 + seed) * sin(d.y * 3.7 + seed * 1.3) + 0.6 * sin(d.z * 6.3 + d.x * 3.0 + seed * 2.1)
		return d * r * (1.0 + s * bumpy)
	for f: Array in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
			[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]:
		var a := p[f[0]]
		var b := p[f[1]]
		var c := p[f[2]]
		var ab := a + b
		var bc := b + c
		var ca := c + a
		for q: Array in [[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]]:
			var x: Vector3 = xf * (bend.call(q[0]) as Vector3)
			var y: Vector3 = xf * (bend.call(q[1]) as Vector3)
			var z: Vector3 = xf * (bend.call(q[2]) as Vector3)
			var n := (y - x).cross(z - x).normalized()
			var mid := xf.origin
			_t(x, y, z, (n * 1.4 + (x - mid).normalized()).normalized(), (n * 1.4 + (y - mid).normalized()).normalized(), (n * 1.4 + (z - mid).normalized()).normalized())


## Ring in der xz-Ebene
func ring(big: float, small: float, xf: Transform3D, color: Variant, seg := 20, sides := 5, glow := false) -> void:
	_use(color, glow)
	var nb := _nb(xf)
	seg = maxi(seg, 48 if big > 2.0 else (28 if big > 0.3 else 18))
	sides = maxi(sides, 8)
	var pt := func(k: int, m: int) -> Array:
		var a := TAU * k / seg
		var b := TAU * m / sides
		var out := Vector3(sin(a), 0, cos(a))
		var n := out * cos(b) + Vector3.UP * sin(b)
		return [xf * (out * big + n * small), (nb * n).normalized()]
	for k in seg:
		for m in sides:
			var a: Array = pt.call(k, m)
			var b: Array = pt.call(k + 1, m)
			var c: Array = pt.call(k + 1, m + 1)
			var d: Array = pt.call(k, m + 1)
			_t(a[0], b[0], c[0], a[1], b[1], c[1])
			_t(a[0], c[0], d[0], a[1], c[1], d[1])


## Rohr entlang von Punkten, r darf je Punkt anders sein
func tube(points: Array, radii: Array, color: Variant, sides := 10, glow := false) -> void:
	_use(color, glow)
	var rings: Array = []
	var side := Vector3.RIGHT
	for i in points.size():
		var dir: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		side = side - dir * side.dot(dir)
		if side.length() < 0.05:
			side = dir.cross(Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT)
		side = side.normalized()
		var other := dir.cross(side)
		var ring: Array = []
		for k in sides + 1:
			var a := TAU * k / sides
			var n := side * cos(a) + other * sin(a)
			ring.append([points[i] + n * radii[i], n, Vector2(a * radii[i], i * 0.3)])
		rings.append(ring)
	for i in points.size() - 1:
		for k in sides:
			var a: Array = rings[i][k]
			var b: Array = rings[i][k + 1]
			var c: Array = rings[i + 1][k + 1]
			var d: Array = rings[i + 1][k]
			_t(a[0], b[0], c[0], a[1], b[1], c[1], a[2], b[2], c[2])
			_t(a[0], c[0], d[0], a[1], c[1], d[1], a[2], c[2], d[2])
	for e in [0, points.size() - 1]:
		if radii[e] > 0.004:
			var n: Vector3 = (points[0] - points[1]).normalized() if e == 0 else (points[-1] - points[-2]).normalized()
			ball(radii[e], Transform3D(Basis(), points[e]), color, 1, glow)
			_use(color, glow)
			n = n


## Glied mit runden Enden
func limb(a: Vector3, b: Vector3, r0: float, r1: float, color: Variant, glow := false) -> void:
	tube([a, a.lerp(b, 0.5), b], [r0, (r0 + r1) * 0.5, r1], color, 12, glow)


## Ein Blatt: gefaltetes Viereck mit Richtung der Krone, damit das Laub weich wirkt
func leaf(p: Vector3, dir: Vector3, side: Vector3, size: float, n: Vector3, color: Variant) -> void:
	_use(color, false)
	var up := dir.cross(side) * size * 0.18
	var a := p
	var b := p + dir * size * 0.5 + side * size * 0.32 + up
	var c := p + dir * size
	var d := p + dir * size * 0.5 - side * size * 0.32 + up
	_t(a, b, c, n, n, n)
	_t(a, c, d, n, n, n)
	_t(a, c, b, n, n, n)
	_t(a, d, c, n, n, n)


## Gebogene Platte einer Kugelschale
func panel(p0: float, p1: float, t0: float, t1: float, r0: float, r1: float, color: Variant, n := 3) -> void:
	_use(color, false)
	var pt := func(u: float, v: float, r: float) -> Vector3:
		var ph := lerpf(p0, p1, u)
		var th := lerpf(t1, t0, v)
		return Vector3(r * sin(th) * sin(ph), r * cos(th), r * sin(th) * cos(ph))
	var e := 0.05
	var face := func(u: float, v: float, r: float) -> Array:   # Rand leicht abgeschrägt
		var edge := minf(minf(u, 1.0 - u), minf(v, 1.0 - v))
		var q: Vector3 = pt.call(u, v, r - (0.0 if edge > 0.001 else 0.012 * r1))
		var m: Vector3 = pt.call(clampf(u, e, 1.0 - e), clampf(v, e, 1.0 - e), r)
		var d := (q - m) * 0.9 + m.normalized() * 0.35
		return [q, m.normalized() if edge > 0.001 else d.normalized(), Vector2(u, v)]
	var lane := [0.0, e, 0.5, 1.0 - e, 1.0]
	for i in 4:
		for j in 4:
			var a: Array = face.call(lane[i], lane[j], r1)
			var b: Array = face.call(lane[i + 1], lane[j], r1)
			var c: Array = face.call(lane[i + 1], lane[j + 1], r1)
			var d: Array = face.call(lane[i], lane[j + 1], r1)
			_t(a[0], b[0], c[0], a[1], b[1], c[1], a[2], b[2], c[2])
			_t(a[0], c[0], d[0], a[1], c[1], d[1], a[2], c[2], d[2])
	var rim := r1 * 0.988
	for i in n:
		var a := float(i) / n
		var b := float(i + 1) / n
		quad(pt.call(a, 0, r0), pt.call(b, 0, r0), pt.call(b, 0, rim), pt.call(a, 0, rim), color)
		quad(pt.call(b, 1, r0), pt.call(a, 1, r0), pt.call(a, 1, rim), pt.call(b, 1, rim), color)
		quad(pt.call(1, a, rim), pt.call(1, a, r0), pt.call(1, b, r0), pt.call(1, b, rim), color)
		quad(pt.call(0, a, r0), pt.call(0, a, rim), pt.call(0, b, rim), pt.call(0, b, r0), color)
	quad(pt.call(1, 0, r0), pt.call(0, 0, r0), pt.call(0, 1, r0), pt.call(1, 1, r0), color)


func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	if _v.is_empty():
		return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _id
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, material())
	return m


func node(shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
