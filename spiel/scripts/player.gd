class_name Player
extends Node3D
## Der kleine Dieb aus der Ich-Sicht. Läuft auf der Kugel, ohne Physik-Engine.

## Wie jedes Werkzeug in den Händen liegt: Drehung, Größe, Hände [Höhe am Stiel, links?]
const GRIP := {
	"spoon": {"rot": Vector3(-0.75, 0.0, 0.55), "size": 1.25, "hands": [[-0.06, false]]},
	"spade": {"rot": Vector3(-0.85, 0.0, 0.62), "size": 1.0, "hands": [[-0.18, false], [0.30, true]]},
	"hammer": {"rot": Vector3(-1.75, 0.0, 0.30), "size": 0.92, "hands": [[-0.2, false], [0.36, true]]},
}

signal hit(cell: int, pos: Vector3)
signal step_taken
signal landed

var state: GameState
var world: World
var cam := Camera3D.new()
var pos := PlanetGrid.START * 85.0     # Füße
var fwd := Vector3.UP                  # Blickrichtung entlang des Bodens
var side := Vector3.UP                 # wandert mit, dreht aber nicht mit: hält Himmel und Licht ruhig
var pitch := -0.15
var vy := 0.0
var on_ground := true
var active := false
var aim_cell := -1
var aim_pos := Vector3.ZERO
var mouse_speed := 1.0
var bob_t := 0.0
# Eingaben, vom Spieler oder vom Testlauf
var auto := false
var build := false                     # Baumodus: Hände leer, Klick baut
var in_move := Vector2.ZERO
var in_dig := false
var in_run := false
var in_jump := false

var _hands := Node3D.new()
var _right := Node3D.new()
var _tools := {}
var _load := MeshInstance3D.new()
var _load_mat := StandardMaterial3D.new()
var _swing := -1.0
var _struck := false
var _step_len := 0.0
var _climb := 0.0
var _kick := 0.0
var _digger := Node3D.new()
var _boom := MeshInstance3D.new()
var _fuel := 0.0
var thrust := false
var eye_h := Balance.EYE
var far_cell := -1                     # Zielfeld im Baumodus


func setup(s: GameState, w: World) -> void:
	state = s
	world = w
	add_child(cam)
	cam.near = 0.04
	cam.far = 900.0
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.add_child(_hands)
	_hands.scale = Vector3.ONE * 0.5
	_hands.add_child(_right)
	_tools["spoon"] = Models.spoon()
	_tools["spade"] = Models.spade()
	_tools["hammer"] = Models.jackhammer()
	for id: String in _tools:
		var t: MeshInstance3D = _tools[id]
		t.rotation = GRIP[id].rot
		t.scale = Vector3.ONE * GRIP[id].size
		_right.add_child(t)
		for h: Array in GRIP[id].hands:
			t.add_child(_hand(t.basis.orthonormalized(), h[0], h[1], GRIP[id].size))
	var lamp := OmniLight3D.new()      # kleine Stirnlampe: Hände und Boden vor den Füßen bleiben gut sichtbar
	lamp.position = Vector3(-0.25, 0.25, 0.1)
	lamp.light_color = Color("#fff0dc")
	lamp.light_energy = 0.55
	lamp.omni_range = 7.0
	lamp.omni_attenuation = 0.8
	lamp.light_specular = 0.6
	cam.add_child(lamp)
	_make_digger()
	var clump := MeshBuilder.new()
	for o: Vector3 in [Vector3(0, 0, 0), Vector3(0.07, 0.03, 0.02), Vector3(-0.06, 0.02, 0.03)]:
		clump.rock(0.085, Transform3D(Basis(), o), "white")
	_load.mesh = clump.mesh()
	_load.material_override = _load_mat
	_load_mat.roughness = 0.95
	_load.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_load.visible = false
	_right.add_child(_load)


## Hand um den Stiel, der Ärmel läuft zur Schulter
func _hand(tool: Basis, y: float, left: bool, size: float) -> MeshInstance3D:
	var arm := Models.arm(left)
	var m := -1.0 if left else 1.0
	var to := tool.inverse() * Vector3(0.45 * m, -0.75, 0.75)
	arm.rotation.y = Vector2(to.z, to.x).angle() - Vector2(-0.55, 0.27 * m).angle()
	arm.position.y = y
	arm.scale = Vector3.ONE / size
	return arm


func up() -> Vector3:
	return pos.normalized()


func eye() -> Vector3:
	return pos + up() * eye_h


func look_dir() -> Vector3:
	return -cam.global_transform.basis.z


func ground(d: Vector3) -> float:
	var h := state.grid.height(d)
	if not state.factory.b.is_empty():
		var t := PlanetGrid.cell_at(d)
		if state.factory.b.has(t):
			h = maxf(h, state.grid.elev[t] - state.grid.dug[t] + (FactoryModels.TOP if state.factory.b[t].id == "belt" else 0.0))
	if state.grid.water_at(d):
		h = -1.1                       # Schwimmen: Kopf bleibt über Wasser
	return Balance.RADIUS + h


func teleport(d: Vector3, look: Vector3) -> void:
	pos = d.normalized() * ground(d.normalized())
	fwd = Geo.flat(look, d)
	side = fwd
	vy = 0.0
	_place_cam()


func turn(rel: Vector2) -> void:
	fwd = fwd.rotated(up(), -rel.x * 0.0022 * mouse_speed).normalized()
	pitch = clampf(pitch - rel.y * 0.0022 * mouse_speed, -1.5, 1.45)


func kick(v: float) -> void:
	_kick = v


func update(dt: float) -> void:
	var u := up()
	if active and not auto:
		in_move = Vector2(int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)),
			int(Input.is_physical_key_pressed(KEY_W)) - int(Input.is_physical_key_pressed(KEY_S)))
		in_run = Input.is_physical_key_pressed(KEY_SHIFT)
		in_jump = Input.is_physical_key_pressed(KEY_SPACE)
		in_dig = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	elif not active:
		in_move = Vector2.ZERO
		in_dig = false
		in_jump = false
	# laufen oder fahren
	var speed: float = Balance.DRIVE * (1.25 if in_run else 1.0) if state.driving else (Balance.RUN if in_run else Balance.WALK)
	speed *= 1.0 + state.effect("legs")
	eye_h = lerpf(eye_h, Balance.EYE_DRIVE if state.driving else Balance.EYE, minf(1.0, dt * 8.0))
	if state.grid.water_at(u):
		speed *= 0.6
	var move := (fwd * in_move.y + fwd.cross(u) * in_move.x)
	var walks := move.length() > 0.01
	if walks:
		move = move.normalized() * speed * dt
	var under := PlanetGrid.cell_at(u)
	if on_ground and state.factory.b.has(under) and state.factory.b[under].id == "belt":
		var next: int = state.factory.step(under, state.factory.b[under].dir)[0]
		move += Geo.flat(PlanetGrid.cell_dir(next) - PlanetGrid.cell_dir(under), u) * state.factory.speed("belt") * FactoryModels.W * dt   # Bänder tragen dich mit
	if move.length() > 0.0001:
		var d := (pos + move).normalized()
		d = world.push_out(d)
		_carry_frame(d)
		pos = d * pos.length()
		u = d
	# Höhe
	var r := pos.length()
	var g := ground(u)
	thrust = false
	if on_ground:
		_fuel = minf(Balance.ROCKET_TIME, _fuel + dt * 2.0)
	elif in_jump and state.has("rocket") and _fuel > 0.0 and vy < 6.0 and not state.driving and r - g < 14.0:
		_fuel -= dt
		vy = minf(6.5, vy + Balance.ROCKET * dt)
		thrust = true
	if in_jump and on_ground and not state.driving:
		vy = Balance.JUMP_BOOTS if state.has("boots") else Balance.JUMP
		on_ground = false
	if on_ground:
		# kleine Stufen sanft hoch und runter, aus Löchern klettert man von allein
		if g < r - 0.9:
			on_ground = false
			vy = 0.0
		else:
			r = move_toward(r, g, dt * maxf(3.5, absf(g - r) * 11.0))
	else:
		vy -= Balance.GRAVITY * dt
		r += vy * dt
		if r <= g:
			r = maxf(r, g - 0.6)
			if vy < -4.0:
				landed.emit()
			vy = 0.0
			on_ground = true
	pos = u * r
	var walking := walks and on_ground
	if walking:
		_step_len += move.length()
		bob_t += dt * (10.5 if in_run else 8.0)
		if _step_len > 1.9:
			_step_len = 0.0
			step_taken.emit()
	_place_cam()
	_aim()
	_dig(dt)
	_animate(dt, walking)


func _carry_frame(d: Vector3) -> void:
	var q := Quaternion(up(), d)
	fwd = Geo.flat(q * fwd, d)
	side = Geo.flat(q * side, d)


func _place_cam() -> void:
	var u := up()
	global_transform = Transform3D(Basis(fwd.cross(u), u, -fwd), pos)
	cam.position = Vector3(0, eye_h + sin(bob_t) * (0.012 if state.driving else 0.025), 0)
	cam.rotation = Vector3(pitch + _kick * 0.03, 0, _kick * 0.01)


func _aim() -> void:
	aim_cell = -1
	far_cell = -1
	if build:
		_aim_far()
		return
	var o := cam.global_position
	var l := look_dir()
	var s := 0.3
	var gap := 0.4                     # knapp über den Rand gezielt zählt auch
	var near := Vector3.ZERO
	var reach := Balance.REACH + state.effect("reach") + (3.0 if state.driving else 0.0)
	while s < reach:
		var p := o + l * s
		var d := p.normalized()
		var h := p.length() - Balance.RADIUS - state.grid.height(d)
		if h <= 0.0:
			near = d
			break
		if h < gap and s > 0.8:
			gap = h
			near = d
		s += 0.06
	if near == Vector3.ZERO:
		return
	aim_pos = state.grid.surface(near)
	aim_cell = state.reachable(PlanetGrid.cell_at(near), near)


## Im Baumodus zielt man weiter und auf ganze Felder
func _aim_far() -> void:
	var o := cam.global_position
	var l := look_dir()
	var s := 0.8
	while s < Balance.BUILD_REACH:
		var p := o + l * s
		var d := p.normalized()
		if p.length() - Balance.RADIUS - state.grid.height(d) <= 0.0:
			far_cell = PlanetGrid.cell_at(d)
			return
		s += 0.1


func _dig(dt: float) -> void:
	if _swing < 0.0:
		if active and in_dig and aim_cell >= 0 and not build:
			_swing = 0.0
			_struck = false
		return
	var len: float = state.tool().time
	_swing += dt / len
	if _swing >= 0.42 and not _struck:
		_struck = true
		if aim_cell >= 0 and active:
			hit.emit(aim_cell, aim_pos)
	if _swing >= 1.0:
		_swing = -1.0
		_load.visible = false


func show_load(color: Color) -> void:
	_load.visible = true
	_load_mat.albedo_color = color


func _animate(dt: float, walking: bool) -> void:
	_kick = move_toward(_kick, 0.0, dt * 6.0)
	var id := state.tool_id()
	_right.visible = not build and not state.driving
	_digger.visible = state.driving
	if state.driving:
		_animate_digger()
		return
	for k: String in _tools:
		_tools[k].visible = k == id
	if id == "hammer":
		var on := _swing >= 0.0
		_load.visible = false
		_right.position = _right.position.lerp(Vector3(0.52, -0.66, -1.0) + (Vector3(-0.16, 0.02, -0.18) if on else Vector3.ZERO), minf(1.0, dt * 14.0))
		if on:
			_right.position += Vector3(randf() - 0.5, sin(_swing * TAU * 2.0), randf() - 0.5) * 0.018
		_right.rotation = Vector3.ZERO
		return
	_load.position = (_tools[id] as Node3D).transform * (Vector3(0, 0.62, 0.06) if id == "spoon" else Vector3(0, 0.88, 0.06))
	_load.scale = Vector3.ONE * (0.9 if id == "spoon" else 1.7)
	var rest := Vector3(0.62, -0.66, -1.05)
	var rot := Vector3.ZERO
	var sway := Vector3(sin(bob_t * 0.5) * 0.02, absf(cos(bob_t * 0.5)) * 0.03, 0) if walking else Vector3.ZERO
	if _swing >= 0.0:
		var a := _swing
		if a < 0.42:                   # zustechen
			var k := ease(a / 0.42, 2.2)
			rest += Vector3(-0.22, 0.02, -0.42) * k
			rot = Vector3(-1.05, 0.0, 0.1) * k
		else:                          # ausheben
			var k := (a - 0.42) / 0.58
			var lift := sin(k * PI) * 0.16
			var b := 1.0 - ease(k, 0.6)
			rest += Vector3(-0.22, 0.02, -0.42) * b + Vector3(0, lift, 0)
			rot = Vector3(-1.05, 0.0, 0.1) * b
	_right.position = _right.position.lerp(rest + sway, minf(1.0, dt * 30.0))
	_right.rotation = _right.rotation.lerp(rot, minf(1.0, dt * 30.0))


func _make_digger() -> void:
	cam.add_child(_digger)
	_digger.scale = Vector3.ONE * 0.5
	_boom.mesh = FactoryModels.digger_arm()
	_boom.position = Vector3(0.55, -1.75, -0.6)
	_boom.rotation.y = PI
	_digger.add_child(_boom)
	var b := MeshBuilder.new()         # Haube, Hebel und Käfig vor dem Fahrer
	b.box(Vector3(2.1, 0.20, 0.5), Models.at(0, -1.12, -1.35, 0.25), "signal", false, 0.09)
	b.box(Vector3(1.0, 0.12, 0.3), Models.at(0, -0.95, -1.25, 0.5), "ink", false, 0.05)
	for i in 3:
		b.ball(0.035, Models.at(-0.25 + i * 0.25, -0.90, -1.17), ["green", "warm", "red"][i], 1, true)
	for s: float in [-1.0, 1.0]:
		b.tube([Vector3(1.95 * s, -1.6, -1.2), Vector3(1.93 * s, 0.2, -1.25), Vector3(1.75 * s, 1.35, -1.1)], [0.035, 0.035, 0.035], "dark", 10)
		b.tube([Vector3(0.62 * s, -1.2, -1.15), Vector3(0.60 * s, -0.80, -1.18)], [0.022, 0.02], "steel", 8)
		b.ball(0.055, Models.at(0.60 * s, -0.77, -1.18), "black")
	_digger.add_child(b.node(false))
	_digger.visible = false


func _animate_digger() -> void:
	var a := _swing if _swing >= 0.0 else 0.0
	var k := sin(clampf(a / 0.42, 0.0, 1.0) * PI * 0.5) if a < 0.42 else 1.0 - ease((a - 0.42) / 0.58, 0.7)
	_boom.rotation.x = -0.32 + 0.52 * k
	_boom.position = Vector3(0.55, -1.75 - 0.15 * k, -0.6 - 0.35 * k)
