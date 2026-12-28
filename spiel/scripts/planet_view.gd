class_name PlanetView
extends Node3D
## Zeichnet die Erde. 384 feste Netze; Löcher entstehen auf der Grafikkarte aus einer Textur.
## Deshalb kostet Graben fast nichts, auch wenn später 60 Roboter gleichzeitig arbeiten.

const CHUNK := 10
const SUB := 3
var grid: PlanetGrid
var mat := ShaderMaterial.new()
var _img: Image
var _tex: ImageTexture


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
	mat.set_shader_parameter("fields", _tex)
	mat.set_shader_parameter("radius", Balance.RADIUS)
	@warning_ignore("integer_division")
	var k := Balance.N / CHUNK
	for f in 6:
		for cy in k:
			for cx in k:
				_chunk(f, cx * CHUNK, cy * CHUNK)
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


func _chunk(f: int, x0: int, y0: int) -> void:
	var n := CHUNK * SUB
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var box := AABB(PlanetGrid.dir_of(f, x0, y0) * Balance.RADIUS, Vector3.ZERO)
	for j in n + 1:
		for i in n + 1:
			var gx := x0 + float(i) / SUB
			var gy := y0 + float(j) / SUB
			if gx > 0.0 and gx < Balance.N and gy > 0.0 and gy < Balance.N:
				gx += (_hash(gx, gy, f) - 0.5) * 0.34
				gy += (_hash(gy, gx, f + 9) - 0.5) * 0.34
			var d := PlanetGrid.dir_of(f, gx, gy)
			v.append(d * Balance.RADIUS)
			uv.append(Vector2(gx, gy))
			uv2.append(Vector2(f, 0))
			box = box.expand(v[-1])
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			var b := a + 1
			var c := a + n + 1
			var e := c + 1
			if (i + j) % 2 == 0:
				ix.append_array(PackedInt32Array([a, c, e, a, e, b]))
			else:
				ix.append_array(PackedInt32Array([a, c, b, b, c, e]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = box.grow(5.0)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)


static func _hash(a: float, b: float, c: float) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453, 1.0)


func _process(_dt: float) -> void:
	if grid == null or grid.changed.is_empty():
		return
	for t: int in grid.changed:
		@warning_ignore("integer_division")
		_img.set_pixel(t % PlanetGrid.W, t / PlanetGrid.W, Color(grid.dug[t], grid.elev[t], 0))
	grid.changed.clear()
	_tex.update(_img)


func aim(pos: Vector3, on: bool) -> void:
	mat.set_shader_parameter("aim_pos", pos)
	mat.set_shader_parameter("aim_on", 1.0 if on else 0.0)
