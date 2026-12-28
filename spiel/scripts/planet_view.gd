class_name PlanetView
extends Node3D
## Zeichnet die Erde: Boden, Meer, Gras und Kiesel. Löcher entstehen auf der Grafikkarte aus einer
## Textur. Deshalb kostet Graben fast nichts, auch wenn später 60 Roboter gleichzeitig arbeiten.

const CHUNK := 10                      # Felder je Kante eines Bodenstücks
const PATCH := 5                       # Felder je Kante eines Grasstücks
const NEAR := 46.0                     # bis hier ist der Boden fein aufgelöst
var grid: PlanetGrid
var mat := ShaderMaterial.new()
var _img: Image
var _tex: ImageTexture
var _far: Array[MeshInstance3D] = []
var _near: Array[MeshInstance3D] = []
var _grass_mat := ShaderMaterial.new()
var _stone_mat := ShaderMaterial.new()
var _grass_mm := MultiMesh.new()
var _stone_mm := MultiMesh.new()
var _patches := {}                     # Schlüssel -> [Gras, Kiesel]
var _free: Array = []
var _at := Vector3.ZERO
var grass_reach := 26.0


func setup(g: PlanetGrid) -> void:
	grid = g
	var data := PackedFloat32Array()
	data.resize(PlanetGrid.W * PlanetGrid.H * 2)
	for t in PlanetGrid.W * PlanetGrid.H:
		data[t * 2] = g.dug[t]
		data[t * 2 + 1] = g.elev[t]
	_img = Image.create_from_data(PlanetGrid.W, PlanetGrid.H, false, Image.FORMAT_RGF, data.to_byte_array())
	_tex = ImageTexture.create_from_image(_img)
	g.changed.clear()
	mat.shader = load("res://shaders/planet.gdshader")
	for n: String in ["soil", "clay", "stone", "ground"]:
		mat.set_shader_parameter("t_" + n, load("res://textures/%s.png" % n))
	_grass_mat.shader = load("res://shaders/scatter.gdshader")
	_stone_mat.shader = _grass_mat.shader
	_stone_mat.set_shader_parameter("grass", false)
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/water.gdshader")
	water.set_shader_parameter("t_wave", load("res://textures/wear.png"))
	for m: ShaderMaterial in [mat, _grass_mat, _stone_mat, water]:
		m.set_shader_parameter("fields", _tex)
		m.set_shader_parameter("radius", Balance.RADIUS)
	var fine := _plate(60)
	var coarse := _plate(20)
	@warning_ignore("integer_division")
	var k := Balance.N / CHUNK
	for f in 6:
		for cy in k:
			for cx in k:
				var c := Vector3(f, cx * CHUNK, cy * CHUNK)
				var box := _box(c, CHUNK)
				var a := _piece(fine, c, box)
				a.visibility_range_end = NEAR
				_near.append(a)
				var b := _piece(coarse, c, box)
				b.visibility_range_begin = NEAR
				_far.append(b)
	var sea := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = Balance.RADIUS - 0.36
	ball.height = ball.radius * 2.0
	ball.radial_segments = 256
	ball.rings = 128
	sea.mesh = ball
	sea.material_override = water
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	_grass_mm.mesh = _tuft()
	_grass_mm.transform_format = MultiMesh.TRANSFORM_3D
	_stone_mm.mesh = _pebble()
	_stone_mm.transform_format = MultiMesh.TRANSFORM_3D
	set_grass(1.0)
	var rim := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = Balance.RADIUS * 1.12
	sphere.height = sphere.radius * 2.0
	rim.mesh = sphere
	var rm := ShaderMaterial.new()
	rm.shader = load("res://shaders/rim.gdshader")
	rim.material_override = rm
	rim.name = "Rim"
	rim.visible = false
	add_child(rim)


## Gras-Dichte je nach Grafikstufe: 0 = aus, 1 = voll
func set_grass(k: float) -> void:
	grass_reach = 26.0 if k > 0.7 else 18.0
	for m: Array in [[_grass_mm, _grass_mat, 38.0 * sqrt(k)], [_stone_mm, _stone_mat, 9.0 * sqrt(k)]]:
		var side := maxi(1, int(m[2]))
		m[0].instance_count = side * side
		for i in side * side:
			m[0].set_instance_transform(i, Transform3D.IDENTITY)
		m[1].set_shader_parameter("side", float(side))
		m[1].set_shader_parameter("reach", grass_reach if k > 0.01 else 0.01)
	_at = Vector3.ZERO


func _plate(n: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for j in n + 1:
		for i in n + 1:
			uv.append(Vector2(float(i) / n, float(j) / n))
			v.append(Vector3(uv[-1].x, uv[-1].y, 0))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			var b := a + 1
			var c := a + n + 1
			var e := c + 1
			ix.append_array(PackedInt32Array([a, c, e, a, e, b] if (i + j) % 2 == 0 else [a, c, b, b, c, e]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func _box(c: Vector3, size: int) -> AABB:
	var b := AABB(PlanetGrid.dir_of(int(c.x), c.y, c.z) * Balance.RADIUS, Vector3.ZERO)
	for o: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0.5, 0.5)]:
		b = b.expand(PlanetGrid.dir_of(int(c.x), c.y + o.x * size, c.z + o.y * size) * Balance.RADIUS)
	return b.grow(3.5)


func _piece(mesh: Mesh, c: Vector3, box: AABB) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.custom_aabb = box
	mi.set_instance_shader_parameter("chunk", c)
	add_child(mi)
	return mi


## Ein Büschel aus gebogenen Halmen
func _tuft() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var n := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 7:
		var a := rng.randf() * TAU
		var o := Vector3(rng.randf_range(-0.13, 0.13), 0, rng.randf_range(-0.13, 0.13))
		var s := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.010, 0.018)
		var lean := Vector3(-sin(a), 0, cos(a)) * rng.randf_range(0.03, 0.12) * (1.0 if i % 2 else -1.0)
		var h := rng.randf_range(0.13, 0.30)
		var p0 := o
		var p1 := o + lean * 0.35 + Vector3(0, h * 0.55, 0)
		var p2 := o + lean + Vector3(0, h, 0)
		for q: Array in [[p0 - s, 0.0], [p0 + s, 0.0], [p1 + s * 0.8, 0.55], [p0 - s, 0.0], [p1 + s * 0.8, 0.55], [p1 - s * 0.8, 0.55], [p1 - s * 0.8, 0.55], [p1 + s * 0.8, 0.55], [p2, 1.0]]:
			v.append(q[0])
			uv.append(Vector2(0, q[1]))
			n.append(Vector3.UP)
	return _raw(v, n, uv)


func _pebble() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.rock(0.055, MeshBuilder.at(Vector3(0, 0.012, 0), Vector3.ZERO, Vector3(1.2, 0.7, 1.0)), "white")
	b.rock(0.024, MeshBuilder.at(Vector3(0.13, 0.006, 0.08)), "white")
	return _raw(b._v, b._n, b._uv)


static func _raw(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Gras und Kiesel nur rund um den Spieler
func look_from(p: Vector3) -> void:
	_grass_mat.set_shader_parameter("eye", p)
	_stone_mat.set_shader_parameter("eye", p)
	var d := p.normalized()
	if _at.distance_to(p) < 2.0:
		return
	_at = p
	var want := {}
	var r := grass_reach + 6.0
	for f in 6:
		if d.dot(PlanetGrid.FN[f]) < 0.2:
			continue
		@warning_ignore("integer_division")
		var k := Balance.N / PATCH
		for y in k:
			for x in k:
				var c := PlanetGrid.dir_of(f, (x + 0.5) * PATCH, (y + 0.5) * PATCH)
				if c.dot(d) > 0.9 and Geo.dist(c, d) < r:
					want[Vector3(f, x * PATCH, y * PATCH)] = true
	for key: Vector3 in _patches.keys():
		if not want.has(key):
			_free.append(_patches[key])
			_patches.erase(key)
			for n: Node3D in _free[-1]:
				n.visible = false
	for key: Vector3 in want:
		if _patches.has(key):
			continue
		if _free.is_empty():
			var pair: Array = []
			for m: Array in [[_grass_mm, _grass_mat], [_stone_mm, _stone_mat]]:
				var mi := MultiMeshInstance3D.new()
				mi.multimesh = m[0]
				mi.material_override = m[1]
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(mi)
				pair.append(mi)
			_free.append(pair)
		var use: Array = _free.pop_back()
		_patches[key] = use
		for n: MultiMeshInstance3D in use:
			n.visible = true
			n.custom_aabb = _box(key, PATCH)
			n.set_instance_shader_parameter("chunk", key)


func _process(_dt: float) -> void:
	if grid == null or grid.changed.is_empty():
		return
	for t: int in grid.changed:
		@warning_ignore("integer_division")
		_img.set_pixel(t % PlanetGrid.W, t / PlanetGrid.W, Color(grid.dug[t], grid.elev[t], 0))
	grid.changed.clear()
	_tex.update(_img)


## Im Weltraum-Blick reicht der grobe Boden überall
func set_space(on: bool) -> void:
	get_node("Rim").visible = on
	for m in _near:
		m.visible = not on
	for m in _far:
		m.visibility_range_begin = 0.0 if on else NEAR
	for key: Vector3 in _patches:
		for n: Node3D in _patches[key]:
			n.visible = not on


func aim(pos: Vector3, on: bool, size := 0.62) -> void:
	mat.set_shader_parameter("aim_pos", pos)
	mat.set_shader_parameter("aim_on", 1.0 if on else 0.0)
	mat.set_shader_parameter("aim_size", size)
