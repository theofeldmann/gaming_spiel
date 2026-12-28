class_name Hq
extends Node3D
## Die Zentrale: Laden, zwei Einwürfe, Startknopf und später die Ziegelpresse.

const SPOTS := {
	"shop": Vector3(0, 1.3, 2.2),
	"sell": Vector3(2.9, 1.0, 1.5),
	"build": Vector3(4.35, 1.0, 1.1),
	"launch": Vector3(-2.7, 0.9, 1.5),
	"press": Vector3(-4.6, 1.4, 1.0),
	"out": Vector3(-3.65, 0.6, 1.45),
}
const LABEL_Y := {"shop": 2.8, "sell": 2.25, "build": 2.25, "launch": 1.75, "press": 3.1, "out": 1.35}
var state: GameState
var labels := {}
var _press := Node3D.new()
var _ram: MeshInstance3D
var _ram_t := 9.0
var _bricks: Array[MeshInstance3D] = []
var _font: Font


func setup(s: GameState, font: Font) -> void:
	state = s
	_font = font
	var b := MeshBuilder.new()          # Sockel, damit nichts schwebt
	b.rod(2.5, 2.35, 3.2, Models.at(0, -1.95, 0), "ink", 14)
	b.box(Vector3(1.1, 3.0, 0.85), Models.at(2.9, -1.6, 1.0), "ink")
	b.box(Vector3(1.1, 3.0, 0.85), Models.at(4.35, -1.6, 0.6), "ink")
	b.box(Vector3(0.9, 3.0, 0.9), Models.at(-2.7, -1.6, 1.1), "ink")
	add_child(b.node())
	add_child(Models.hq())
	for h: Array in [["sell", true], ["build", false]]:
		var n := Models.hatch(h[1])
		n.position = SPOTS[h[0]] * Vector3(1, 0, 1) - Vector3(0, 0.1, 0.5)
		add_child(n)
	var l := Models.lever()
	l.position = SPOTS.launch * Vector3(1, 0, 1) - Vector3(0, 0.05, 0.4)
	add_child(l)
	_press.position = Vector3(-4.6, 0, 0.0)
	add_child(_press)
	_press.add_child(Models.press())
	b = MeshBuilder.new()
	b.box(Vector3(2.2, 3.0, 1.5), Models.at(0, -1.6, 0), "ink")
	_press.add_child(b.node())
	b = MeshBuilder.new()
	b.rod(0.09, 0.09, 0.9, Models.at(0, 0.45, 0), "metal", 6)
	b.box(Vector3(0.7, 0.3, 0.6), Models.at(0, 0, 0), "signal")
	_ram = b.node()
	_ram.position = Vector3(0.62, 1.65, 0)
	_press.add_child(_ram)
	for i in 12:
		var m := MeshInstance3D.new()
		m.mesh = Models.brick()
		@warning_ignore("integer_division")
		m.position = Vector3(0.55 + (i % 3) * 0.45, 0.1 + (i / 3) * 0.21, 1.0)
		_press.add_child(m)
		_bricks.append(m)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#c07bff")
	lamp.light_energy = 1.6
	lamp.omni_range = 7.0
	lamp.position = Vector3(0, 2.4, 3.4)
	add_child(lamp)
	for id: String in SPOTS.keys() + ["hq"]:
		var t := Label3D.new()
		t.font = font
		t.font_size = 64
		t.pixel_size = 0.0037
		t.outline_size = 22
		t.outline_modulate = Color("#0a0a24")
		t.modulate = Color("#f0e6ff")
		t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		t.position = Vector3(SPOTS[id].x, LABEL_Y[id], SPOTS[id].z + (0.8 if id == "shop" else 0.0)) if id != "hq" else Vector3(0.35, 3.75, 0.6)
		if id == "hq":
			t.pixel_size = 0.0055
			t.modulate = Color("#c99bff")
		add_child(t)
		labels[id] = t
	refresh()


func refresh() -> void:
	for id: String in labels:
		labels[id].text = T.t("s_" + id)
	_press.visible = state.has("press")
	labels.press.visible = _press.visible
	labels.out.visible = _press.visible and state.press_bricks >= 1.0


func place() -> void:
	var r := 0.0
	for o: Vector2 in [Vector2.ZERO, Vector2(2.5, 0), Vector2(-2.5, 0), Vector2(0, 2.5), Vector2(0, -2.5)]:
		var d := Geo.offset(state.hq_dir, o.x, o.y)
		r = maxf(r, Balance.RADIUS + state.grid.height(d))
	transform = Transform3D(Geo.stand(state.hq_dir, state.hq_yaw), state.hq_dir * r)


func spot(id: String) -> Vector3:
	return global_transform * (SPOTS[id] as Vector3)


func tube() -> Vector3:
	return global_transform * Vector3(-0.5, 4.2, -0.6)


func stamp() -> void:
	_ram_t = 0.0


func _process(dt: float) -> void:
	_ram_t += dt
	_ram.position.y = 1.75 - 0.55 * maxf(0.0, 1.0 - absf(_ram_t - 0.1) / 0.1)
	if state != null and _press.visible:
		for i in _bricks.size():
			_bricks[i].visible = i < state.press_bricks - 0.5
		labels.out.visible = state.press_bricks >= 1.0
