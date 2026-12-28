class_name MeshBuilder
extends RefCounted
## Baut kantige Formen aus Dreiecken. Alle Modelle des Spiels entstehen hier im Code.

const C := {
	"signal": Color("#c07bff"), "ink": Color("#0a0a24"), "white": Color("#eef4ff"), "black": Color("#0b0d1e"), "dark": Color("#2b3264"),
	"cream": Color("#e2dcef"), "wood": Color("#a8734c"), "leaf": Color("#23885c"), "leaf2": Color("#2f9f63"), "metal": Color("#d3def7"),
	"steel": Color("#6c7db0"), "stone": Color("#8e9bc4"), "brick": Color("#dd5f48"), "clay": Color("#e0884f"), "soil": Color("#99583a"),
	"land": Color("#3ecf6a"), "ice": Color("#bfe8ff"), "glass": Color("#4fd0cc"), "warm": Color("#ffc94d"), "skin": Color("#f0c9a0"),
	"sack": Color("#c99b62"), "red": Color("#ff5a5a"),
}
static var _mat: StandardMaterial3D
static var _glow: StandardMaterial3D

var _v := [PackedVector3Array(), PackedVector3Array()]
var _n := [PackedVector3Array(), PackedVector3Array()]
var _c := [PackedColorArray(), PackedColorArray()]


static func material(glow := false) -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.85
		_mat.metallic_specular = 0.25
		_glow = StandardMaterial3D.new()
		_glow.vertex_color_use_as_albedo = true
		_glow.vertex_color_is_srgb = true
		_glow.albedo_color = Color(1.5, 1.5, 1.5)
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _glow if glow else _mat


static func col(c: Variant) -> Color:
	return c if c is Color else C[c]


## a, b, c gegen den Uhrzeigersinn von außen gesehen
func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, glow := false) -> void:
	var g := 1 if glow else 0
	var n := (b - a).cross(c - a).normalized()
	_v[g].append_array(PackedVector3Array([a, c, b]))
	_n[g].append_array(PackedVector3Array([n, n, n]))
	_c[g].append_array(PackedColorArray([color, color, color]))


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, glow := false) -> void:
	tri(a, b, c, color, glow)
	tri(a, c, d, color, glow)


static func at(pos: Vector3, rot := Vector3.ZERO, scale := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot).scaled_local(scale), pos)


func box(size: Vector3, xf: Transform3D, color: Variant, glow := false) -> void:
	var c := col(color)
	var h := size * 0.5
	var p: Array[Vector3] = []
	for k in 8:
		p.append(xf * Vector3(h.x if k & 1 else -h.x, h.y if k & 2 else -h.y, h.z if k & 4 else -h.z))
	quad(p[4], p[5], p[7], p[6], c, glow)
	quad(p[1], p[0], p[2], p[3], c, glow)
	quad(p[5], p[1], p[3], p[7], c, glow)
	quad(p[0], p[4], p[6], p[2], c, glow)
	quad(p[6], p[7], p[3], p[2], c, glow)
	quad(p[0], p[1], p[5], p[4], c, glow)


## Säule oder Kegel, steht auf der y-Achse, Mitte im Ursprung
func rod(r0: float, r1: float, h: float, xf: Transform3D, color: Variant, seg := 8, glow := false) -> void:
	var c := col(color)
	for k in seg:
		var a := TAU * k / seg
		var b := TAU * (k + 1) / seg
		var p0 := Vector3(sin(a) * r0, -h / 2, cos(a) * r0)
		var p1 := Vector3(sin(b) * r0, -h / 2, cos(b) * r0)
		var q0 := Vector3(sin(a) * r1, h / 2, cos(a) * r1)
		var q1 := Vector3(sin(b) * r1, h / 2, cos(b) * r1)
		if r0 > 0.0:
			tri(xf * p0, xf * p1, xf * q1, c, glow)
			tri(xf * p1, xf * p0, xf * Vector3(0, -h / 2, 0), c, glow)
		if r1 > 0.0:
			tri(xf * p0, xf * q1, xf * q0, c, glow)
			tri(xf * q0, xf * q1, xf * Vector3(0, h / 2, 0), c, glow)


func ball(r: float, xf: Transform3D, color: Variant, detail := 1, glow := false, top := 1.0, bottom := -1.0) -> void:
	var c := col(color)
	var seg := 7 if detail <= 1 else 12
	var rows := 5 if detail <= 1 else 8
	for j in rows:
		var t0 := lerpf(asin(bottom), asin(top), float(j) / rows)
		var t1 := lerpf(asin(bottom), asin(top), float(j + 1) / rows)
		var o0 := (j % 2) * 0.5
		var o1 := 0.5 - o0
		for k in seg:
			var pt := func(turn: float, th: float) -> Vector3:
				var a := TAU * turn / seg
				return xf * (Vector3(sin(a) * cos(th), sin(th), cos(a) * cos(th)) * r)
			var a0: Vector3 = pt.call(k + o0, t0)
			var a1: Vector3 = pt.call(k + 1 + o0, t0)
			var b0: Vector3 = pt.call(k + o1, t1)
			var b1: Vector3 = pt.call(k + 1 + o1, t1)
			if o0 == 0.0:
				if cos(t0) > 0.001:
					tri(a0, a1, b0, c, glow)
				if cos(t1) > 0.001:
					tri(a1, b1, b0, c, glow)
			else:
				if cos(t0) > 0.001:
					tri(a0, a1, b1, c, glow)
				if cos(t1) > 0.001:
					tri(a0, b1, b0, c, glow)


func rock(r: float, xf: Transform3D, color: Variant, glow := false) -> void:
	var c := col(color)
	var g := 1.618
	var p: Array[Vector3] = [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g),
		Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]
	for f: Array in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
			[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]:
		tri(xf * (p[f[0]].normalized() * r), xf * (p[f[1]].normalized() * r), xf * (p[f[2]].normalized() * r), c, glow)


## Ring in der xz-Ebene
func ring(big: float, small: float, xf: Transform3D, color: Variant, seg := 20, sides := 5, glow := false) -> void:
	var c := col(color)
	for k in seg:
		for m in sides:
			var q: Array[Vector3] = []
			for o: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var a := TAU * (k + o.x) / seg
				var b := TAU * (m + o.y) / sides
				q.append(xf * Vector3(sin(a) * (big + cos(b) * small), sin(b) * small, cos(a) * (big + cos(b) * small)))
			quad(q[0], q[1], q[2], q[3], c, glow)


## Gebogene Platte einer Kugelschale
func panel(p0: float, p1: float, t0: float, t1: float, r0: float, r1: float, color: Variant, n := 3) -> void:
	var c := col(color)
	var pt := func(u: float, v: float, r: float) -> Vector3:
		var ph := lerpf(p0, p1, u)
		var th := lerpf(t1, t0, v)
		return Vector3(r * sin(th) * sin(ph), r * cos(th), r * sin(th) * cos(ph))
	for i in n:
		for j in n:
			var u0 := float(i) / n
			var u1 := float(i + 1) / n
			var v0 := float(j) / n
			var v1 := float(j + 1) / n
			quad(pt.call(u0, v0, r1), pt.call(u1, v0, r1), pt.call(u1, v1, r1), pt.call(u0, v1, r1), c)
			quad(pt.call(u1, v0, r0), pt.call(u0, v0, r0), pt.call(u0, v1, r0), pt.call(u1, v1, r0), c)
		var a := float(i) / n
		var b := float(i + 1) / n
		quad(pt.call(a, 0, r0), pt.call(b, 0, r0), pt.call(b, 0, r1), pt.call(a, 0, r1), c)
		quad(pt.call(b, 1, r0), pt.call(a, 1, r0), pt.call(a, 1, r1), pt.call(b, 1, r1), c)
		quad(pt.call(1, a, r1), pt.call(1, a, r0), pt.call(1, b, r0), pt.call(1, b, r1), c)
		quad(pt.call(0, a, r0), pt.call(0, a, r1), pt.call(0, b, r1), pt.call(0, b, r0), c)


func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	for g in 2:
		if _v[g].is_empty():
			continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _v[g]
		a[Mesh.ARRAY_NORMAL] = _n[g]
		a[Mesh.ARRAY_COLOR] = _c[g]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(m.get_surface_count() - 1, material(g == 1))
	return m


func node(shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
