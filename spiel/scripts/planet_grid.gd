class_name PlanetGrid
extends RefCounted
## Reine Daten der Erde: 6 Würfelseiten mit je 80 x 80 Feldern, auf eine Kugel gezogen.
## Jedes Feld hat einen Index "t" in einem Atlas mit einem Rand von einem Feld je Seite.
## Der Rand spiegelt die Nachbarseite, damit es an den Kanten keine Risse gibt.

const N := Balance.N
const M := N + 2
const W := M * 6
const H := M
const FN: Array[Vector3] = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
const FR: Array[Vector3] = [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(-1, 0, 0)]
const FU: Array[Vector3] = [Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(0, 1, 0)]
const WATER := -0.3
static var START := Vector3(0.12, 0.16, 1.0).normalized()

var dug := PackedFloat32Array()
var elev := PackedFloat32Array()
var changed := {}                      # Atlas-Indizes, die die Anzeige neu laden muss
var blocked := {}                      # Felder, auf denen noch jemand wohnt
var units := 0.0                       # alles, was schon abgetragen ist
var _border := {}                      # Rand-Index -> echtes Feld
var _mirror := {}                      # Feld -> Rand-Indizes
var _corners: Array[PackedInt32Array] = []
var _zone_dug := PackedFloat32Array()
var _zone_max := PackedFloat32Array()


func _init() -> void:
	dug.resize(W * H)
	elev.resize(W * H)
	_make_borders()
	_make_elevation()


static func idx(f: int, i: int, j: int) -> int:
	return (j + 1) * W + f * M + i + 1


static func dir_of(f: int, gx: float, gy: float) -> Vector3:
	var a := tan((gx / N * 2.0 - 1.0) * PI / 4.0)
	var b := tan((gy / N * 2.0 - 1.0) * PI / 4.0)
	return (FN[f] + FR[f] * a + FU[f] * b).normalized()


static func face_of(d: Vector3) -> int:
	var x := absf(d.x)
	var y := absf(d.y)
	var z := absf(d.z)
	if x >= y and x >= z:
		return 0 if d.x > 0.0 else 1
	if y >= x and y >= z:
		return 2 if d.y > 0.0 else 3
	return 4 if d.z > 0.0 else 5


static func to_grid(d: Vector3) -> Vector3:
	var f := face_of(d)
	var n := d.dot(FN[f])
	var gx := (atan(d.dot(FR[f]) / n) * 4.0 / PI + 1.0) * 0.5 * N
	var gy := (atan(d.dot(FU[f]) / n) * 4.0 / PI + 1.0) * 0.5 * N
	return Vector3(gx, gy, f)


static func cell_at(d: Vector3) -> int:
	var g := to_grid(d)
	return idx(int(g.z), clampi(int(g.x), 0, N - 1), clampi(int(g.y), 0, N - 1))


static func cell_dir(t: int) -> Vector3:
	var x := t % W
	@warning_ignore("integer_division")
	var f := x / M
	@warning_ignore("integer_division")
	return dir_of(f, x - f * M - 0.5, t / W - 0.5)


func neighbour(t: int, dx: int, dy: int) -> int:
	var t2 := t + dx + dy * W
	return _border.get(t2, t2)


func neighbours4(t: int) -> PackedInt32Array:
	return PackedInt32Array([neighbour(t, 1, 0), neighbour(t, -1, 0), neighbour(t, 0, 1), neighbour(t, 0, -1)])


func _mix(a: PackedFloat32Array, g: Vector3) -> float:
	var x := g.x - 0.5
	var y := g.y - 0.5
	var i := floori(x)
	var j := floori(y)
	var fx := x - i
	var fy := y - j
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var t := idx(int(g.z), i, j)
	return lerpf(lerpf(a[t], a[t + 1], fx), lerpf(a[t + W], a[t + W + 1], fx), fy)


## Höhe der Oberfläche über dem Radius, in Metern. Am Ufer bleibt ein Damm stehen.
func height(d: Vector3) -> float:
	var g := to_grid(d)
	var e := _mix(elev, g)
	return e - _mix(dug, g) * smoothstep(-0.36, 0.08, e)


func dug_at(d: Vector3) -> float:
	return _mix(dug, to_grid(d))


## Echtes Feld oder nur Rand im Atlas?
static func is_field(t: int) -> bool:
	var x := (t % W) % M
	@warning_ignore("integer_division")
	var y := t / W
	return x > 0 and x <= N and y > 0 and y <= N


func is_water(t: int) -> bool:
	return elev[t] < WATER


func water_at(d: Vector3) -> bool:
	return _mix(elev, to_grid(d)) < WATER


func surface(d: Vector3) -> Vector3:
	return d * (Balance.RADIUS + height(d))


func set_dug(t: int, v: float) -> void:
	var z := zone_of(t)
	_zone_dug[z] += minf(v, Balance.TOP_DEPTH) - minf(dug[t], Balance.TOP_DEPTH)
	units += (v - dug[t]) * Balance.UNITS_PER_M
	_put(dug, t, v)


func _put(a: PackedFloat32Array, t: int, v: float) -> void:
	a[t] = v
	changed[t] = true
	if _mirror.has(t):
		for m: int in _mirror[t]:
			a[m] = v
			changed[m] = true
		for c in _corners:
			if c[1] == t or c[2] == t or c[3] == t:
				a[c[0]] = (a[c[1]] + a[c[2]] + a[c[3]]) / 3.0
				changed[c[0]] = true


static func zone_of(t: int) -> int:
	var x := t % W
	@warning_ignore("integer_division")
	var f := x / M
	@warning_ignore("integer_division")
	return f * 16 + ((t / W - 1) / Balance.ZONE) * 4 + (x - f * M - 1) / Balance.ZONE


func zone_share(z: int) -> float:
	return _zone_dug[z] / _zone_max[z] if _zone_max[z] > 0.0 else 0.0


func zone_cells(z: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	@warning_ignore("integer_division")
	var f := z / 16
	@warning_ignore("integer_division")
	var zy := (z % 16) / 4
	var zx := z % 4
	for j in Balance.ZONE:
		for i in Balance.ZONE:
			out.append(idx(f, zx * Balance.ZONE + i, zy * Balance.ZONE + j))
	return out


func _make_borders() -> void:
	var e := 0.0001
	for f in 6:
		for k in N:
			var c := k + 0.5
			for b: Array in [[idx(f, -1, k), -e, c], [idx(f, N, k), N + e, c], [idx(f, k, -1), c, -e], [idx(f, k, N), c, N + e]]:
				var src := cell_at(dir_of(f, b[1], b[2]))
				_border[b[0]] = src
				if not _mirror.has(src):
					_mirror[src] = PackedInt32Array()
				var list: PackedInt32Array = _mirror[src]
				list.append(b[0])
				_mirror[src] = list
	for f in 6:
		for c: Array in [[-1, -1, 0, 0], [N, -1, N - 1, 0], [-1, N, 0, N - 1], [N, N, N - 1, N - 1]]:
			_corners.append(PackedInt32Array([idx(f, c[0], c[1]), idx(f, c[2], c[3]), _border[idx(f, c[0], c[3])], _border[idx(f, c[2], c[1])]]))


func _make_elevation() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.85
	noise.fractal_octaves = 3
	var hills := FastNoiseLite.new()
	hills.seed = 5
	hills.frequency = 5.0
	hills.fractal_octaves = 2
	_zone_dug.resize(96)
	_zone_max.resize(96)
	for f in 6:
		for j in N:
			for i in N:
				var d := dir_of(f, i + 0.5, j + 0.5)
				var ang := d.angle_to(START)
				var n := noise.get_noise_3dv(d) + 0.02
				n = lerpf(n, 0.4, 1.0 - smoothstep(0.35, 0.75, ang))
				var h := maxf(-0.7 + n * 7.0, -3.2)
				if n > 0.0:
					var flat := smoothstep(0.20, 0.40, ang)
					h = 0.3 * smoothstep(0.0, 0.06, n) + (hills.get_noise_3dv(d) + 0.45) * 1.7 * flat * smoothstep(0.03, 0.2, n)
					h = maxf(h, 0.12)
				var t := idx(f, i, j)
				_put(elev, t, h)
				if h > WATER:
					_zone_max[zone_of(t)] += Balance.TOP_DEPTH


func to_save() -> String:
	var out := PackedFloat32Array()
	for f in 6:
		for j in N:
			for i in N:
				var t := idx(f, i, j)
				if dug[t] > 0.0:
					out.append(t)
					out.append(dug[t])
	return "" if out.is_empty() else Marshalls.raw_to_base64(out.to_byte_array())


func from_save(s: String) -> void:
	if s == "":
		return
	var a := Marshalls.base64_to_raw(s).to_float32_array()
	for k in range(0, a.size() - 1, 2):
		set_dug(int(a[k]), a[k + 1])
