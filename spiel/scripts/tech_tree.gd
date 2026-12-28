class_name TechTree
extends Control
## Der Skilltree: Felder mit Bildchen, verbunden durch leuchtende Linien.

const CARD := Vector2(226, 112)
const GAP := Vector2(24, 20)
const LEFT := 152.0
var s: GameState
var hud: Hud
var _at := {}


func setup(h: Hud, state: GameState) -> void:
	hud = h
	s = state
	custom_minimum_size = Vector2(LEFT + 6 * CARD.x + 5 * GAP.x + 12, 5 * CARD.y + 4 * GAP.y + 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for y in 5:
		var l := h.caps(T.t("row_%d" % y), 16, Hud.SOFT)
		l.position = Vector2(0, y * (CARD.y + GAP.y) + CARD.y * 0.5 - 12)
		add_child(l)
	for t: Dictionary in Balance.TECH:
		var p := Vector2(LEFT + t.x * (CARD.x + GAP.x), 4 + t.y * (CARD.y + GAP.y))
		_at[t.id] = p
		add_child(_node(t, p))


func _node(t: Dictionary, p: Vector2) -> Button:
	var state := s.tech_state(t.id)
	var b := Button.new()
	b.position = p
	b.size = CARD
	b.custom_minimum_size = CARD
	var fill := {"open": Color(0.20, 0.12, 0.38, 0.97), "ready": Color(0.32, 0.17, 0.60, 0.98), "poor": Color(0.10, 0.10, 0.25, 0.97), "locked": Color(0.08, 0.09, 0.20, 0.97), "later": Color(0.05, 0.06, 0.14, 0.97)}
	var edge := {"open": Hud.VIOLET, "ready": Color("#f3dcff"), "poor": Color(0.75, 0.48, 1.0, 0.6), "locked": Color(0.45, 0.48, 0.7, 0.35), "later": Color(0.45, 0.48, 0.7, 0.35)}
	var style := Hud.box(fill[state], edge[state], Vector2(8, 6), 4 if state == "ready" else 2)
	style.set_corner_radius_all(12)
	if state == "ready":
		style.shadow_color = Color(0.75, 0.48, 1.0, 0.45)
		style.shadow_size = 12
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = (fill[state] as Color).lightened(0.12)
	hover.border_color = Color.WHITE
	for k: String in ["normal", "pressed"]:
		b.add_theme_stylebox_override(k, style)
	for k: String in ["hover", "focus"]:
		b.add_theme_stylebox_override(k, hover)
	var r := Hud.row(8)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.offset_left = 8
	r.offset_right = -6
	var pic := hud.picture(t.id, 60)
	if state in ["locked", "later"]:
		pic.modulate = Color(0.62, 0.64, 0.85, 0.75)
	r.add_child(pic)
	var v := Hud.column(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var text := T.t("i_" + t.id).replace("lufthammer", "luft-\nhammer").replace("Raketenr", "Raketen-\nr")
	var size := 24                     # so groß, wie das längste Wort in das Feld passt
	while size > 16 and _widest(text, size) > CARD.x - 84.0:
		size -= 1
	var name := hud.label(text, size, Hud.TEXT if not state in ["locked", "later"] else Hud.SOFT, true)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD
	name.add_theme_constant_override("line_spacing", -3)
	v.add_child(name)
	var line := ""
	match state:
		"open": line = T.t("tree_open")
		"later": line = T.t("tree_later")
		_: line = "%s €" % T.num(t.cost)
	v.add_child(hud.label(line, 21, {"open": Color("#8ff0b8"), "ready": Color("#ffe08a"), "poor": Hud.SOFT, "locked": Hud.SOFT, "later": Hud.SOFT}[state], true))
	r.add_child(v)
	b.add_child(r)
	b.pressed.connect(func() -> void:
		hud.tell_tech(t, s)
		if s.tech_state(t.id) == "ready":
			hud.action.emit("tech", t.id))
	b.mouse_entered.connect(func() -> void: hud.tell_tech(t, s))
	b.focus_entered.connect(func() -> void: hud.tell_tech(t, s))
	b.set_meta("tech", t.id)
	return b


func _widest(text: String, size: int) -> float:
	var w := 0.0
	for word: String in text.replace("\n", " ").split(" "):
		w = maxf(w, hud.f7.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	return w


func _draw() -> void:
	for t: Dictionary in Balance.TECH:
		for a: String in t.after:
			var on: bool = s.unlocked.has(a)
			var got: bool = s.unlocked.has(t.id)
			var c := Color(0.75, 0.48, 1.0, 0.95) if got else (Color(0.75, 0.48, 1.0, 0.45) if on else Color(0.45, 0.48, 0.7, 0.28))
			var p: Vector2 = _at[a] + CARD * 0.5
			var q: Vector2 = _at[t.id] + CARD * 0.5
			var pts := PackedVector2Array()
			if absf(p.y - q.y) < 1.0:
				pts = PackedVector2Array([p, q])
			elif absf(p.x - q.x) < 1.0:
				pts = PackedVector2Array([p, q])
			else:                      # durch die Lücke zwischen den Spalten
				var side := signf(q.x - p.x)
				var x := q.x - side * (CARD.x * 0.5 + GAP.x * 0.5)
				var y := p.y + signf(q.y - p.y) * (CARD.y * 0.5 + GAP.y * 0.5)
				pts = PackedVector2Array([p, Vector2(p.x, y), Vector2(x, y), Vector2(x, q.y), q])
			if got:
				draw_polyline(pts, Color(0.75, 0.48, 1.0, 0.22), 13.0, true)
			draw_polyline(pts, c, 4.0, true)
