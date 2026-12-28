class_name World
extends Node3D
## Alles, was auf der Erde steht und herumfliegt.

signal collected(mat: String)
signal boom(d: Vector3)
signal pocketed(money: float)

const MAX_BITS := 420
const MAT := {"e": "soil", "l": "clay", "s": "stone", "z": "brick", "k": "gravel", "b": "concrete"}
const MAX_PUFFS := 160
var state: GameState
var planet := PlanetView.new()
var hq := Hq.new()
var station := StationView.new()
var factory := FactoryView.new()
var digger := Node3D.new()             # geparkter Minibagger
var barrow: MeshInstance3D
var env := Environment.new()
var sky_mat := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var props: Array = []                  # {id, kind, d, yaw, s, mm, i, r}
var house_dir := Vector3.ZERO
var winch_dir := Vector3.ZERO
var house := Node3D.new()
var hook_pos: Array[Vector3] = []
var krause_says := ""

var _font: Font
var _mm := {}
var _fixed: Array = []                 # Dinge, die mit dem Boden sinken: [node, d, front]
var _solid: Array = []                 # [d, radius]
var _bits: Array = []
var _bits_mm := MultiMesh.new()
var _puff_mm := MultiMesh.new()
var _barrow_pos := Vector3.ZERO
var _barrow_heap := MeshInstance3D.new()
var _heap_n := -1
var _heap_mat := ""
var _capsules: Array = []
var _crackers: Array = []
var _hooks: Array[MeshInstance3D] = []
var _marks: Array[MeshInstance3D] = []  # zeigen, wo ums Haus noch Boden weg muss
var _winch := Node3D.new()
var _handle: MeshInstance3D
var _cable := MeshInstance3D.new()
var _krause: MeshInstance3D
var _speech := Label3D.new()
var _house_fly := -1.0
var _house_from := Transform3D()
var _settle_t := 0.0
var _close: Array = []
var _close_at := Vector3.ZERO


func setup(s: GameState, font: Font) -> void:
	state = s
	_font = font
	_make_sky()
	add_child(planet)
	planet.setup(s.grid)
	var a := PlanetGrid.START
	house_dir = PlanetGrid.cell_dir(PlanetGrid.cell_at(Geo.offset(a, -6.5, 9.0)))
	winch_dir = Geo.offset(house_dir, 3.6, -3.4)
	state.keep[PlanetGrid.cell_at(winch_dir)] = true
	var c := PlanetGrid.cell_at(house_dir)
	s.house_dir = house_dir
	var ring := PackedInt32Array()
	for y in [-1, 0, 1]:
		for x in [-1, 0, 1]:
			if x != 0 or y != 0:
				ring.append(s.grid.neighbour(c, x, y))
	s.house_cells = ring
	if not s.house_gone:
		s.grid.blocked[c] = true
	if s.hq_dir == Vector3.ZERO:
		var h := Geo.offset(a, 5.8, 9.0)
		s.place_hq(h, a - h)
	_plant()
	_make_house()
	add_child(hq)
	hq.setup(s, font)
	hq.place()
	barrow = Models.barrow()
	barrow.add_child(_barrow_heap)
	add_child(barrow)
	add_child(factory)
	factory.setup(s, font)
	_make_digger()
	add_child(station)
	station.setup(s)
	_make_bits()
	settle(true)


func _make_sky() -> void:
	sky_mat.shader = load("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8a94c4")
	env.ambient_light_energy = 0.50
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.4
	env.ssao_power = 1.4
	env.ssao_light_affect = 0.15
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.06
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.010
	env.volumetric_fog_albedo = Color("#9aa0c8")
	env.volumetric_fog_emission = Color("#141a40")
	env.volumetric_fog_emission_energy = 0.5
	env.volumetric_fog_length = 70.0
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_ambient_inject = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun.light_color = Color("#e2e7fb")
	sun.light_energy = 1.55
	sun.light_angular_distance = 0.6
	sun.light_volumetric_fog_energy = 1.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	add_child(sun)


## Himmel, Licht und Station an der Spielfigur ausrichten
func follow(p: Player) -> void:
	var u := p.up()
	var east := p.side.cross(u)
	sky_mat.set_shader_parameter("up", u)
	sky_mat.set_shader_parameter("space", 0.0)
	planet.look_from(p.pos)
	var from := (u * 0.62 - east * 0.72 + p.side * 0.40).normalized()
	sky_mat.set_shader_parameter("moon", from)
	sky_mat.set_shader_parameter("band", (east * 0.7 + u * 0.55 - p.side * 0.45).normalized())
	sun.look_at_from_position(p.pos + from * 60.0, p.pos, u)
	var az := p.side.rotated(u, -0.62)
	station.position = p.pos + (u * sin(0.30) + az * cos(0.30)) * 215.0
	station.basis = Geo.stand((u + az * 0.25).normalized(), p.pos - station.position + east * 30.0)


# ---------- Pflanzen, Zaun, Nachbarn ----------

func _multi(key: String, mesh: Mesh, n: int, shadow: bool) -> void:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = mesh
	m.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	mi.custom_aabb = AABB(Vector3.ONE * -95.0, Vector3.ONE * 190.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_mm[key] = m


func _plant() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var a := PlanetGrid.START
	var list: Array = []
	for o: Array in [[-11.5, 5.5, 1.25], [13.0, 13.5, 1.2], [2.0, 17.0, 1.0], [-3.0, 18.5, 1.3], [-12.0, 14.0, 1.0], [14.0, 3.0, 1.05], [-9.0, -6.0, 1.2], [7.0, -9.0, 1.1]]:
		list.append(["tree", Geo.offset(a, o[0], o[1]), o[2]])
	for i in 46:
		var x := rng.randf_range(-15, 15)
		var y := rng.randf_range(-10, 17)
		if Vector2(x - 5.8, y - 9.0).length() > 5.6 and Vector2(x + 6.5, y - 9.0).length() > 2.8 and Vector2(x, y - 4.0).length() > 2.6:
			list.append(["flower%d" % (i % 4), Geo.offset(a, x, y), rng.randf_range(0.8, 1.3)])
	var tries := 0
	while list.size() < 460 and tries < 6000:
		tries += 1
		var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if state.grid.height(d) < 0.12 or Geo.dist(d, a) < 19.0:
			continue
		if tries % 3 == 0:
			list.append(["tree", d, rng.randf_range(0.8, 1.5)])
		else:
			for k in 3:
				list.append(["flower%d" % rng.randi_range(0, 3), Geo.offset(d, rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5)), rng.randf_range(0.8, 1.3)])
	var count := {}
	for l: Array in list:
		count[l[0]] = count.get(l[0], 0) + 1
	_multi("tree", Models.tree(), count.tree, true)
	var colors := ["white", "signal", "warm", "ice"]
	for k in 4:
		_multi("flower%d" % k, Models.flower(colors[k]), count["flower%d" % k], false)
	var at := {}
	for i in list.size():
		var l: Array = list[i]
		var n: int = at.get(l[0], 0)
		at[l[0]] = n + 1
		props.append({"id": "%s_%d" % [l[0], n], "kind": "tree" if l[0] == "tree" else "flower", "d": l[1], "yaw": rng.randf() * TAU, "s": l[2], "mm": l[0], "i": n})
	# Zaun
	for i in 11:
		var n := MeshInstance3D.new()
		n.mesh = Models.fence()
		add_child(n)
		_fixed.append([n, Geo.offset(a, -3.6 + i * 0.78, 14.6), -a.cross(Vector3.UP).cross(a)])
	# Laternen
	for o: Vector2 in [Vector2(-2.6, 10.4), Vector2(-10.6, 1.0)]:
		var l := Models.lantern()
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("#ffc470")
		lamp.light_energy = 2.2
		lamp.omni_range = 9.0
		lamp.position = Vector3(0, 2.4, 0)
		l.add_child(lamp)
		add_child(l)
		var d := Geo.offset(a, o.x, o.y)
		_fixed.append([l, d, a])
		_solid.append([d, 0.35])
	# Nachbarhäuser, die später geklaut werden
	var walls := ["cream", "clay", "steel", "ice"]
	var roofs := ["brick", "signal", "red", "dark"]
	var made := 0
	tries = 0
	while made < 14 and tries < 4000:
		tries += 1
		var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if made < 4:
			d = Geo.offset(a, rng.randf_range(-60, 60), rng.randf_range(-60, 60))
		if state.grid.height(d) < 0.12 or Geo.dist(d, a) < 26.0:
			continue
		var h := MeshInstance3D.new()
		h.mesh = Models.small_house(walls[made % 4], roofs[(made * 3 + 1) % 4])
		add_child(h)
		_fixed.append([h, d, a])
		_solid.append([d, 1.9])
		state.grid.blocked[PlanetGrid.cell_at(d)] = true
		made += 1


## Dinge auf den Boden stellen. Ist unter einer Pflanze der Boden weg, wird sie eingesteckt.
func settle(all := false, near := Vector3.ZERO) -> void:
	for p: Dictionary in (props if all else near_props(near, 7.0)):
		var gone: bool = state.taken.has(p.id)
		if not gone and state.grid.dug_at(p.d) > (0.55 if p.kind == "tree" else 0.12):
			take(p)
			gone = true
		var b := Geo.stand(p.d, Vector3.UP).rotated(p.d, p.yaw).scaled(Vector3.ONE * (0.0001 if gone else p.s))
		_mm[p.mm].set_instance_transform(p.i, Transform3D(b, state.grid.surface(p.d)))
	factory.touch()
	for f: Array in _fixed:
		if all or Geo.dist(f[1], near) < 20.0:
			f[0].transform = Transform3D(Geo.stand(f[1], f[2]), state.grid.surface(f[1]))


func take(p: Dictionary) -> void:
	if state.taken.has(p.id):
		return
	state.taken[p.id] = true
	var m := Balance.TREE_MONEY if p.kind == "tree" else Balance.FLOWER_MONEY
	state.bonus(m)
	burst(state.grid.surface(p.d) + p.d * 0.6, MeshBuilder.C["leaf2"], 9 if p.kind == "tree" else 3, 2.6)
	pocketed.emit(m)


func near_props(d: Vector3, r: float) -> Array:
	# Liste der Umgebung merken, damit nicht in jedem Bild alle Pflanzen geprüft werden
	if d.dot(_close_at) < cos(5.0 / Balance.RADIUS):
		_close_at = d
		_close = props.filter(func(p: Dictionary) -> bool: return p.d.dot(d) > cos(12.0 / Balance.RADIUS))
	return (_close if r <= 7.0 else props).filter(func(p: Dictionary) -> bool: return not state.taken.has(p.id) and p.d.dot(d) > cos(r / Balance.RADIUS))


func push_out(d: Vector3) -> Vector3:
	var list: Array = _solid.duplicate()
	if not state.factory.b.is_empty():
		var c := PlanetGrid.cell_at(d)
		for y in [-1, 0, 1]:
			for x in [-1, 0, 1]:
				var t := state.grid.neighbour(state.grid.neighbour(c, x, 0), 0, y)
				if state.factory.b.has(t) and state.factory.b[t].id != "belt":
					list.append([PlanetGrid.cell_dir(t), 1.0])
	if state.has("digger") and not state.driving and state.digger_dir != Vector3.ZERO:
		list.append([state.digger_dir, 1.5])
	if not state.house_gone and _house_fly < 0.0:
		list.append([house_dir, 2.0])
	if state.house_open():
		list.append([winch_dir, 0.75])
	var hb := Geo.stand(state.hq_dir, state.hq_yaw)
	list.append([state.hq_dir, 2.55])
	for o: Array in [[2.9, 1.0, 0.75], [4.35, 0.6, 0.75], [-2.7, 1.1, 0.5]] + ([[-4.6, 0.0, 1.25]] if state.has("press") else []):
		list.append([(state.hq_dir * Balance.RADIUS + hb.x * o[0] + hb.z * o[1]).normalized(), o[2]])
	for p: Dictionary in near_props(d, 3.0):
		if p.kind == "tree":
			list.append([p.d, 0.45])
	for s: Array in list:
		var gap: float = Geo.dist(d, s[0])
		if gap < s[1]:
			var out := Geo.flat(d - s[0], s[0])
			d = (s[0] + out * (s[1] / Balance.RADIUS)).normalized()
	return d


# ---------- Gartenhaus ----------

func _make_house() -> void:
	add_child(house)
	var m := Models.garden_house()
	m.scale = Vector3.ONE * 0.82
	house.add_child(m)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#ffc060")
	lamp.light_energy = 1.2
	lamp.omni_range = 5.0
	lamp.position = Vector3(0.7, 1.4, 2.4)
	house.add_child(lamp)
	_krause = Models.krause()
	_krause.position = Vector3(0.66, 1.42, 1.32)
	_krause.scale = Vector3.ONE * 0.85
	house.add_child(_krause)
	_speech.font = _font
	_speech.font_size = 56
	_speech.outline_size = 20
	_speech.outline_modulate = Color("#0a0a24")
	_speech.pixel_size = 0.005
	_speech.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_speech.no_depth_test = true
	_speech.render_priority = 5
	_speech.outline_render_priority = 4
	_speech.position = Vector3(0.66, 2.35, 1.9)
	house.add_child(_speech)
	for i in 4:
		var h := Models.hook()
		var p := Vector3((1 if i % 2 else -1) * 1.65, 0.62, (1 if i < 2 else -1) * 1.4)
		h.position = p
		h.rotation.y = atan2(p.x, p.z)
		house.add_child(h)
		_hooks.append(h)
		hook_pos.append(p)
	for i in state.house_cells.size():
		var b := MeshBuilder.new()
		b.rod(0.0, 0.2, 0.42, Transform3D.IDENTITY, "signal", 5, true)
		var k := b.node(false)
		add_child(k)
		_marks.append(k)
	add_child(_winch)
	_winch.add_child(Models.winch())
	_handle = Models.winch_handle()
	_handle.position = Vector3(0.5, 1.05, 0)
	_winch.add_child(_handle)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.05
	cm.height = 1.0
	cm.radial_segments = 6
	_cable.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#c07bff")
	_cable.material_override = mat
	_cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cable)


func house_base() -> Transform3D:
	var h := Balance.RADIUS + state.grid.height(house_dir) - 0.05
	return Transform3D(Geo.stand(house_dir, PlanetGrid.START - house_dir), house_dir * h)


func fly_house() -> void:
	_house_fly = 0.0
	_house_from = house.transform


func _house_tick(dt: float, player: Vector3) -> void:
	var step := state.house_step()
	house.visible = not state.house_gone or _house_fly >= 0.0
	_winch.visible = state.house_open() or _house_fly >= 0.0
	_cable.visible = step == "lift" or _house_fly >= 0.0
	if not house.visible:
		return
	var up := house_dir
	if _house_fly >= 0.0:
		_house_fly += dt / 5.0
		var k := ease(clampf(_house_fly, 0.0, 1.0), 2.4)
		house.transform = Transform3D(_house_from.basis.scaled(Vector3.ONE * (1.0 + k * 1.6)), _house_from.origin.lerp(station.position, k))
		if randf() < dt * 30.0:
			smoke(house.position - up * 0.4, 0.5)
		if _house_fly >= 1.0:
			_house_fly = -1.0
			station.refresh()
			burst(station.position, MeshBuilder.C["signal"], 26, 22.0, 5.0)
	else:
		var base := house_base()
		var sway := sin(state.time * 1.7) * 0.05 * minf(1.0, state.lift * 6.0)
		base.origin += up * state.lift * 11.0
		base.basis = base.basis * Basis(Vector3(0, 0, 1), sway)
		house.transform = base
	if _cable.visible:
		var a := house.position + house.basis.y * 3.9
		var b := a + (station.position - a).normalized() * 90.0
		_cable.transform = Transform3D(Geo.stand((b - a).normalized(), up) * Basis.from_scale(Vector3(1, a.distance_to(b), 1)), (a + b) / 2.0)
	_winch.transform = Transform3D(Geo.stand(winch_dir, PlanetGrid.START - winch_dir), state.grid.surface(winch_dir))
	_handle.rotation.x = -state.lift * Balance.HOUSE_LIFT_TIME * 5.0
	for i in _marks.size():
		var t := state.house_cells[i]
		_marks[i].visible = step == "dig" and state.grid.dug[t] < Balance.HOUSE_DEPTH - 0.02
		if _marks[i].visible:
			var d := PlanetGrid.cell_dir(t)
			d = (d + Geo.flat(d - house_dir, house_dir) * 0.55 / Balance.RADIUS).normalized()
			_marks[i].transform = Transform3D(Geo.stand(d, house_dir), state.grid.surface(d) + d * (0.65 + 0.12 * sin(state.time * 4.0 + i)))
	for i in 4:
		_hooks[i].visible = (step in ["hook", "lift"] and (state.hooks[i] or fmod(state.time, 0.8) < 0.5)) or _house_fly >= 0.0
	# Herr Krause schaut aus dem Fenster
	var near := player.distance_to(house.position) < 13.0
	var talk := ""
	if _house_fly >= 0.0:
		talk = "k_go"
	elif step == "lift":
		talk = "k_lift" if state.lift > 0.05 else "k_hook"
	elif step == "hook":
		talk = "k_hook"
	elif state.house_dug() > 0:
		talk = "k_dig"
	elif near:
		talk = "k_idle"
	_krause.visible = near or talk != ""
	_krause.position.y = 1.42 + sin(state.time * 2.0) * 0.03
	_speech.visible = near or _house_fly >= 0.0
	_speech.text = "" if talk == "" else T.t(talk)


func spot_hook(i: int) -> Vector3:
	return house.transform * hook_pos[i]


func spot_winch() -> Vector3:
	return _winch.transform * Vector3(0.6, 1.1, 0.3)


# ---------- Brocken, Rauch, Böller, Kapseln ----------

func _make_bits() -> void:
	_bits_mm.transform_format = MultiMesh.TRANSFORM_3D
	_bits_mm.use_colors = true
	_bits_mm.mesh = Models.rock("white")
	_bits_mm.instance_count = MAX_BITS
	_bits_mm.visible_instance_count = 0
	var qm := QuadMesh.new()
	qm.size = Vector2(2.6, 2.6)
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/puff.gdshader")
	pm.set_shader_parameter("t_wear", load("res://textures/wear.png"))
	qm.material = pm
	_puff_mm.transform_format = MultiMesh.TRANSFORM_3D
	_puff_mm.use_custom_data = true
	_puff_mm.mesh = qm
	_puff_mm.instance_count = MAX_PUFFS
	_puff_mm.visible_instance_count = 0
	var pi := MultiMeshInstance3D.new()
	pi.multimesh = _puff_mm
	pi.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	pi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pi)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _bits_mm
	mi.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)


func _bit(p: Vector3, v: Vector3, s: float, c: Color, life: float, mode: String, mat := "") -> void:
	if _bits.size() < 240:
		_bits.append({"p": p, "v": v, "s": s, "c": c, "life": life, "age": 0.0, "mode": mode, "mat": mat, "r": Vector3(randf(), randf(), randf()).normalized(), "w": randf_range(2, 9)})


static func mat_color(m: String) -> Color:
	return MeshBuilder.C[MAT[m]]


## Erde spritzt aus dem Loch und fliegt zu dir
func dig_bits(p: Vector3, mat: String, n: int, toward: Vector3) -> void:
	var u := p.normalized()
	for i in n:
		var c := mat_color(mat)
		c = c.lightened(randf() * 0.12) if randf() < 0.6 else c.darkened(randf() * 0.2)
		var v := u * randf_range(2.2, 4.4) + (toward - p).normalized() * randf_range(0.0, 1.2) + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 2.4
		_bit(p + u * 0.05, v, randf_range(0.05, 0.13), c, 3.0, "home" if i < maxi(1, n / 2) else "fall", mat)


	for i in (2 if n < 10 else 4):
		smoke(p + u * 0.15 + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 0.4, randf_range(0.10, 0.2), mat_color(mat).lightened(0.25), 1.1)


func burst(p: Vector3, c: Color, n: int, power: float, size := 1.0) -> void:
	for i in n:
		_bit(p, (p.normalized() * 0.8 + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 2.0) * power, randf_range(0.07, 0.2) * size, c.lightened(randf() * 0.2), 1.3, "fall")


func smoke(p: Vector3, s: float, c := Color("#a9a4d4"), life := 1.8) -> void:
	_bit(p, Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 0.6, s, c, life * randf_range(0.8, 1.2), "smoke")


func _bits_tick(dt: float, player: Vector3) -> void:
	var target := _barrow_pos + _barrow_pos.normalized() * 0.8 if state.has("barrow") else player + player.normalized() * 0.9
	var n := 0
	var puffs := 0
	for i in range(_bits.size() - 1, -1, -1):
		var b: Dictionary = _bits[i]
		b.age += dt
		var u: Vector3 = b.p.normalized()
		var s: float = b.s
		match b.mode:
			"smoke":
				b.v *= 1.0 - minf(1.0, dt * 1.5)
				b.p += (b.v + u * 0.25) * dt
				if b.age < b.life and puffs < MAX_PUFFS:
					var k: float = b.age / b.life
					_puff_mm.set_instance_transform(puffs, Transform3D(Basis.from_scale(Vector3.ONE * s * (0.6 + 1.5 * sqrt(k))), b.p))
					var pc: Color = b.c
					pc.a = 0.5 * smoothstep(0.0, 0.12, k) * (1.0 - k) * (1.0 - k)
					_puff_mm.set_instance_custom_data(puffs, pc)
					puffs += 1
			"home":
				if b.age < 0.32:
					b.v -= u * Balance.GRAVITY * dt
				else:
					var to: Vector3 = target - b.p
					b.v = b.v.lerp(to.normalized() * 11.0, minf(1.0, dt * 9.0))
					if to.length() < 0.5 or b.age > 1.6:
						collected.emit(b.mat)
						b.life = 0.0
				b.p += b.v * dt
			"fall":
				b.v -= u * Balance.GRAVITY * dt
				b.p += b.v * dt
				var g := Balance.RADIUS + state.grid.height(u)
				if b.p.length() < g + s * 0.4 and b.p.length() > 60.0 and b.p.length() < 100.0:
					b.p = u * (g + s * 0.4)
					b.v *= 0.35
					b.w *= 0.5
				s *= minf(1.0, (b.life - b.age) * 2.0)
		if b.age >= b.life:
			_bits.remove_at(i)
			continue
		if n < MAX_BITS and b.mode != "smoke":
			_bits_mm.set_instance_transform(n, Transform3D(Basis(b.r, b.age * b.w).scaled(Vector3.ONE * maxf(0.001, s)), b.p))
			_bits_mm.set_instance_color(n, b.c)
			n += 1
	# liegende Brocken nach Böllern
	var free := state.free_space() > 0.05
	for i in range(state.loose.size() - 1, -1, -1):
		var l: Dictionary = state.loose[i]
		var d := Vector3(l.d[0], l.d[1], l.d[2])
		var p := state.grid.surface(d) + d * 0.1
		if free and player.distance_to(p) < 2.6:
			var took := state.pick_up(l.mat, l.n)
			l.n -= took
			_bit(p, d * 2.5, 0.2, mat_color(l.mat), 3.0, "home", l.mat)
			free = state.free_space() > 0.05
			if l.n < 0.05:
				state.loose.remove_at(i)
				continue
		if n < MAX_BITS:
			_bits_mm.set_instance_transform(n, Transform3D(Basis(Vector3(d.y, d.z, d.x), i * 1.7).scaled(Vector3.ONE * (0.12 + 0.02 * minf(8.0, l.n))), p))
			_bits_mm.set_instance_color(n, mat_color(l.mat))
			n += 1
	_bits_mm.visible_instance_count = n
	_puff_mm.visible_instance_count = puffs


func throw_cracker(from: Vector3, v: Vector3) -> void:
	var c := Models.cracker()
	add_child(c)
	_crackers.append({"n": c, "p": from, "v": v, "t": Balance.CRACKER_FUSE})


## Noch nicht explodierte Böller zurück in die Tasche
func return_crackers() -> void:
	for c: Dictionary in _crackers:
		c.n.queue_free()
		state.crackers += 1
	_crackers.clear()


func _cracker_tick(dt: float) -> void:
	for c: Dictionary in _crackers.duplicate():
		c.t -= dt
		var u: Vector3 = c.p.normalized()
		c.v -= u * Balance.GRAVITY * dt
		c.p += c.v * dt
		var g := Balance.RADIUS + state.grid.height(u) + 0.1
		if c.p.length() < g:
			c.p = u * g
			c.v = Geo.flat(c.v, u) * c.v.length() * 0.35
		c.n.transform = Transform3D(Basis(u, c.t * 9.0) * Geo.stand(u, Vector3.UP) * Basis(Vector3.RIGHT, 1.2), c.p)
		if randf() < dt * 40.0:
			_bit(c.p + u * 0.2, u * 2.0 + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 2.0, 0.03, Color("#ffc94d"), 0.4, "fall")
		if c.t <= 0.0:
			c.n.queue_free()
			_crackers.erase(c)
			var d: Vector3 = c.p.normalized()
			var got := state.explode(d)
			for m: String in ["e", "l", "s"]:
				var parts := ceili(got[m] / 7.0)
				for i in parts:
					var a := randf() * TAU
					var r := randf_range(1.0, 3.8)
					state.add_loose(Geo.offset(d, cos(a) * r, sin(a) * r), m, got[m] / parts)
			burst(c.p, MeshBuilder.C["soil"], 26, 6.0, 1.2)
			burst(c.p, MeshBuilder.C["warm"], 10, 5.0, 0.8)
			for i in 16:
				smoke(c.p + u * 0.5 + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 2.4, randf_range(0.16, 0.4))
			boom.emit(d)


func launch_capsule(from := hq.tube(), up := state.hq_dir) -> void:
	var c := Models.capsule()
	add_child(c)
	_capsules.append({"n": c, "t": 0.0, "from": from, "up": up})
	for i in 10:
		smoke(from + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5), 0.45)


func _capsule_tick(dt: float) -> void:
	for c: Dictionary in _capsules.duplicate():
		c.t += dt / Balance.FLIGHT_TIME
		if c.t >= 1.0:
			c.n.queue_free()
			_capsules.erase(c)
			continue
		var k := ease(c.t, 1.9)
		var a: Vector3 = c.from
		var m: Vector3 = a + c.up * 70.0
		var e := station.position
		var p := a.lerp(m, k).lerp(m.lerp(e, k), k)
		var v := (m - a).lerp(e - m, k).normalized()
		c.n.transform = Transform3D(Geo.stand(v, c.up if absf(v.dot(c.up)) < 0.95 else Vector3.RIGHT).scaled(Vector3.ONE * (1.0 + c.t * 5.0)), p)
		if randf() < dt * 45.0:
			smoke(p - v * (1.0 + c.t * 4.0), 0.3 + c.t * 1.4)


# ---------- Schubkarre ----------

func _barrow_tick(dt: float, player: Vector3, fwd: Vector3) -> void:
	barrow.visible = state.has("barrow") and not state.driving
	if not barrow.visible:
		return
	var u := player.normalized()
	if _barrow_pos == Vector3.ZERO or _barrow_pos.distance_to(player) > 25.0:
		_barrow_pos = state.grid.surface((player + fwd * 2.2 - fwd.cross(u) * 2.0).normalized())
	var want := player + fwd * 1.9 - fwd.cross(u) * 2.1
	var to := want - _barrow_pos
	var d := _barrow_pos.normalized()
	if _barrow_pos.distance_to(player) > 3.6 or _barrow_pos.distance_to(player) < 1.3:
		d = push_out((_barrow_pos + to.normalized() * minf(to.length(), 8.5 * dt)).normalized())
		if to.length() > 0.3:
			barrow.basis = Basis(Quaternion(barrow.basis.orthonormalized()).slerp(Quaternion(Geo.stand(d, to)), minf(1.0, dt * 6.0)))
	_barrow_pos = d * lerpf(_barrow_pos.length(), Balance.RADIUS + state.grid.height(d), minf(1.0, dt * 10.0))
	barrow.transform = Transform3D(Geo.stand(d, barrow.basis.z), _barrow_pos)
	var n := ceili(state.carried() / state.capacity() * 14.0)
	var top := "e"
	for m: String in state.carry:
		if state.carry[m] > state.carry[top]:
			top = m
	if n != _heap_n or top != _heap_mat:
		_heap_n = n
		_heap_mat = top
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		var b := MeshBuilder.new()
		for i in n:
			var y := 0.68 + i * 0.022
			var w := 0.36 * (1.0 - i / 24.0)
			var xf := Models.at(rng.randf_range(-w, w), y, rng.randf_range(-w, w) * 1.4, i, i * 2.0, 0)
			if top in ["z", "b"]:
				b.box(Vector3(0.36, 0.18, 0.22), xf, MAT[top], false, 0.02)
			else:
				b.rock(rng.randf_range(0.14, 0.22), xf, MAT[top])
		_barrow_heap.mesh = b.mesh() if n > 0 else null


func _make_digger() -> void:
	add_child(digger)
	var a := MeshInstance3D.new()
	a.mesh = FactoryModels.digger_body()
	digger.add_child(a)
	var b := MeshInstance3D.new()
	b.mesh = FactoryModels.digger_arm()
	b.position = Vector3(0.35, 1.0, 0.4)
	digger.add_child(b)
	digger.visible = false


func _digger_tick() -> void:
	digger.visible = state.has("digger") and not state.driving and state.digger_dir != Vector3.ZERO
	if digger.visible:
		digger.transform = Transform3D(Geo.stand(state.digger_dir, PlanetGrid.START - state.digger_dir + Vector3(0.01, 0.02, 0)), state.grid.surface(state.digger_dir))


func update(dt: float, p: Player) -> void:
	factory.update(dt, p.pos)
	_digger_tick()
	_barrow_tick(dt, p.pos, p.fwd)
	_house_tick(dt, p.pos)
	_bits_tick(dt, p.pos)
	_cracker_tick(dt)
	_capsule_tick(dt)
	_settle_t -= dt
	if _settle_t <= 0.0:
		_settle_t = 0.4
		settle(false, p.up())
