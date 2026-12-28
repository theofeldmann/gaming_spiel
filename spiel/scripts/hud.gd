class_name Hud
extends CanvasLayer
## Anzeige, Laden und Menüs. Immer nur ein Fenster gleichzeitig.

signal action(id: String, arg: Variant)

const VIOLET := Color("#c07bff")
const SOFT := Color("#e9dcff")
const TEXT := Color("#f6f2ff")
const DIM := Color("#aeb6dc")
const PANEL := Color(0.02, 0.04, 0.09, 0.84)

var f5: Font
var f7: Font
var title_font: Font
var root := Control.new()
var play := Control.new()              # Anzeige beim Graben
var window: Control                    # offenes Fenster
var window_id := ""
var fade := ColorRect.new()
var tons: Label
var bar: ProgressBar
var percent: Label
var money: Label
var money_box: PanelContainer
var tool_name: Label
var segs: HBoxContainer
var load_text: Label
var prompt: PanelContainer
var prompt_key: Label
var prompt_text: Label
var cross: ColorRect
var goals: VBoxContainer
var toasts: VBoxContainer
var banner: Control
var keys: VBoxContainer
var tab_label: Label
var l_earth: PanelContainer
var l_vault: PanelContainer
var l_you: PanelContainer
var fps: Label
var tool_box: PanelContainer
var slots: HBoxContainer
var build_box: VBoxContainer
var build_name: Label
var build_info: Label
var plant_info: Label
var tree_info: Label
var _slot_sig := ""
var _goal_sig := ""
var _keys_sig := ""
var _shown_money := 0.0


func _init() -> void:
	f5 = load("res://fonts/rubik-latin-500-normal.woff2")
	f7 = load("res://fonts/rubik-latin-700-normal.woff2")
	title_font = load("res://fonts/bungee-latin-400-normal.woff2")


# ---------- Bausteine ----------

static func box(fill := PANEL, border := Color(0.75, 0.48, 1.0, 0.55), pad := Vector2(22, 12), width := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(5)
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	return s


func label(text: String, size: int, color := TEXT, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", f7 if bold else f5)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func outlined(l: Label, w := 8) -> Label:
	l.add_theme_constant_override("outline_size", w)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.13, 0.75))
	return l


func caps(text: String, size := 20, color := TEXT) -> Label:
	var l := label(text.to_upper(), size, color, true)
	var v := FontVariation.new()
	v.base_font = f7
	v.spacing_glyph = 3
	l.add_theme_font_override("font", v)
	return l


func panel(child: Control, pad := Vector2(22, 12)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(PANEL, Color(0.75, 0.48, 1.0, 0.55), pad))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(child)
	return p


func button(text: String, id: String, arg: Variant = null, main := false, size := 28) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", f7)
	b.add_theme_font_size_override("font_size", size)
	var normal := box(VIOLET if main else Color(0.10, 0.12, 0.27, 0.95), VIOLET, Vector2(26, 14))
	var hover := box(Color("#d6a6ff") if main else Color(0.22, 0.18, 0.45, 0.98), Color("#e6caff"), Vector2(26, 14))
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, Color.WHITE, Vector2(26, 14), 3))
	b.add_theme_stylebox_override("disabled", box(Color(0.07, 0.08, 0.17, 0.9), Color(0.4, 0.4, 0.6, 0.4), Vector2(26, 14)))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color("#140a2e") if main else TEXT)
	b.add_theme_color_override("font_disabled_color", DIM)
	b.pressed.connect(func() -> void: action.emit(id, arg))
	return b


static func place(c: Control, ax: float, ay: float, offset := Vector2.ZERO) -> Control:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = offset.x
	c.offset_right = offset.x
	c.offset_top = offset.y
	c.offset_bottom = offset.y
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH if ax == 0.5 else (Control.GROW_DIRECTION_END if ax < 0.5 else Control.GROW_DIRECTION_BEGIN)
	c.grow_vertical = Control.GROW_DIRECTION_BOTH if ay == 0.5 else (Control.GROW_DIRECTION_END if ay < 0.5 else Control.GROW_DIRECTION_BEGIN)
	return c


static func column(gap: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func row(gap: int) -> HBoxContainer:
	var v := HBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func key(text: String, size := 24) -> PanelContainer:
	var l := label(text, size, Color("#140a2e"), true)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(VIOLET, VIOLET, Vector2(12, 3)))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p


# ---------- Aufbau ----------

func _ready() -> void:
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	fade.color = Color(0.03, 0.04, 0.13, 0.0)
	build()


## Wird bei einem Sprachwechsel neu gebaut
func build() -> void:
	play.queue_free()
	play = Control.new()
	play.set_anchors_preset(Control.PRESET_FULL_RECT)
	play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(play)
	root.move_child(play, 0)
	if fade.get_parent() == null:
		fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(fade)
	_goal_sig = ""
	_keys_sig = ""
	var top := column(4)
	play.add_child(place(top, 0.5, 0.0, Vector2(0, 26)))
	var h := outlined(caps(T.t("left"), 22))
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(h)
	tons = outlined(label("", 50, VIOLET, true), 10)
	tons.add_theme_color_override("font_shadow_color", Color(0.75, 0.48, 1.0, 0.35))
	tons.add_theme_constant_override("shadow_outline_size", 18)
	tons.add_theme_constant_override("shadow_offset_x", 0)
	tons.add_theme_constant_override("shadow_offset_y", 0)
	tons.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(tons)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(620, 8)
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.0
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", box(Color(0.55, 0.6, 0.85, 0.35), Color.TRANSPARENT, Vector2.ZERO, 0))
	bar.add_theme_stylebox_override("fill", box(VIOLET, Color.TRANSPARENT, Vector2.ZERO, 0))
	top.add_child(bar)
	percent = outlined(caps("", 20))
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(percent)
	toasts = column(8)
	toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	play.add_child(place(toasts, 0.5, 0.0, Vector2(0, 205)))
	money = label("0 €", 46, VIOLET, true)
	money_box = panel(money, Vector2(28, 10))
	var mv := column(8)
	mv.add_child(money_box)
	money_box.size_flags_horizontal = Control.SIZE_SHRINK_END
	plant_info = outlined(label("", 23, SOFT, true), 8)
	plant_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mv.add_child(plant_info)
	play.add_child(place(mv, 1.0, 0.0, Vector2(-40, 34)))
	# Bauleiste
	build_box = column(10)
	build_name = outlined(label("", 32, TEXT, true), 10)
	build_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	build_box.add_child(build_name)
	build_info = outlined(label("", 24, SOFT), 8)
	build_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	build_box.add_child(build_info)
	slots = row(8)
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	build_box.add_child(slots)
	build_box.visible = false
	_slot_sig = ""
	play.add_child(place(build_box, 0.5, 1.0, Vector2(0, -28)))
	goals = column(10)
	play.add_child(place(goals, 0.0, 0.0, Vector2(40, 34)))
	# Werkzeug und Ladung
	var v := column(8)
	tool_name = label("", 30, TEXT, true)
	tool_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tool_name)
	segs = row(6)
	for i in 10:
		var c := ColorRect.new()
		c.custom_minimum_size = Vector2(38, 10)
		segs.add_child(c)
	v.add_child(segs)
	load_text = label("", 22, SOFT)
	load_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(load_text)
	tool_box = panel(v, Vector2(28, 14))
	play.add_child(place(tool_box, 0.5, 1.0, Vector2(0, -34)))
	keys = column(10)
	play.add_child(place(keys, 0.0, 1.0, Vector2(40, -34)))
	cross = ColorRect.new()
	cross.color = Color(1, 1, 1, 0.9)
	cross.custom_minimum_size = Vector2(6, 6)
	play.add_child(place(cross, 0.5, 0.5))
	var r := row(14)
	prompt_key = label("E", 26, Color("#140a2e"), true)
	var kp := PanelContainer.new()
	kp.add_theme_stylebox_override("panel", box(VIOLET, VIOLET, Vector2(13, 3)))
	kp.add_child(prompt_key)
	r.add_child(kp)
	prompt_text = label("", 27, TEXT, false)
	r.add_child(prompt_text)
	prompt = panel(r, Vector2(18, 10))
	prompt.visible = false
	play.add_child(place(prompt, 0.5, 0.5, Vector2(0, 90)))
	l_earth = panel(caps(T.t("earth"), 26), Vector2(30, 14))
	l_vault = panel(caps(T.t("vault"), 26), Vector2(30, 14))
	l_you = panel(label(T.t("you"), 22, TEXT, true), Vector2(16, 8))
	for l: Control in [l_earth, l_vault, l_you]:
		l.visible = false
		play.add_child(l)
	fps = outlined(label("", 22, TEXT))
	fps.visible = false
	play.add_child(place(fps, 1.0, 1.0, Vector2(-40, -34)))


# ---------- Laufende Anzeige ----------

func update(s: GameState, dt: float, space: bool) -> void:
	tons.text = T.group(GameState.tons_left(s.grid.units)) + " t"
	bar.value = maxf(s.share(), 0.006 if s.grid.units > 0.0 else 0.0)
	var p := s.share() * 100.0
	percent.text = (T.t("under") if p < 0.0001 else T.t("stolen") % T.num(p, 4 if p < 0.1 else 2)).to_upper()
	if _shown_money != s.money:
		_shown_money = move_toward(_shown_money, s.money, maxf(1.0, absf(s.money - _shown_money) * dt * 8.0))
	money.text = "%s €" % T.group(str(floori(_shown_money + 0.001)))
	tool_name.text = T.t(s.tool_id())
	var c := s.carried()
	var full := s.free_space() < 0.01
	for i in 10:
		segs.get_child(i).color = (Color("#ffc94d") if full else VIOLET) if c / s.capacity() * 10.0 > i + 0.001 else Color(0.35, 0.4, 0.6, 0.5)
	load_text.text = "%d / %d" % [floori(c + 0.01), s.capacity()]
	if c >= 0.5:
		load_text.text += "   " + T.amounts(_whole(s.carry))
	cross.visible = not space
	tool_box.visible = not space and not build_box.visible
	var info: PackedStringArray = []
	if s.factory.demand > 0.0 or s.factory.supply > Balance.POWER_BASE:
		info.append(T.t("power_info") % [s.factory.demand, s.factory.supply])
	if s.factory.income > 0.5:
		info.append(T.t("income") % roundi(s.factory.income))
	plant_info.text = "\n".join(info)
	plant_info.modulate = Color("#ffc46b") if s.factory.power() < 0.99 else Color.WHITE
	for l: Control in [l_earth, l_vault, l_you]:
		l.visible = space


static func _whole(d: Dictionary) -> Dictionary:
	var out := {}
	for m: String in d:
		out[m] = floorf(d[m] + 0.01)
	return out


## Bauleiste zeigen. ids = freigeschaltete Gebäude, at = ausgewähltes
func set_build(on: bool, ids: Array, at: int, s: GameState, note: String) -> void:
	build_box.visible = on
	if not on:
		return
	var id: String = ids[at]
	build_name.text = "%s: %d €" % [T.t("i_" + id), s.factory.price(id)]
	build_info.text = note if note != "" else T.t("i_%s_d" % id)
	build_info.modulate = Color("#ffc46b") if note != "" else Color.WHITE
	var sig := str(ids, at)
	if sig == _slot_sig:
		return
	_slot_sig = sig
	for c in slots.get_children():
		c.queue_free()
	for i in ids.size():
		var on_it := i == at
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", box(Color(0.22, 0.14, 0.42, 0.96) if on_it else PANEL, Color("#e6caff") if on_it else Color(0.75, 0.48, 1.0, 0.45), Vector2(6, 6), 4 if on_it else 2))
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pic := picture(ids[i], 92)
		p.add_child(pic)
		if i < 10:
			var n := outlined(label(str((i + 1) % 10), 22, TEXT, true), 6)
			n.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			p.add_child(n)
		slots.add_child(p)


func picture(id: String, size: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Icons.get_icon(id)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func set_goals(list: Array) -> void:
	var sig := str(list)
	if sig == _goal_sig:
		return
	_goal_sig = sig
	for c in goals.get_children():
		c.queue_free()
	for g: Array in list:
		var v := column(2)
		v.add_child(caps(g[0], 21, VIOLET))
		var t := label(g[1], 25, TEXT)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(370, 0)
		v.add_child(t)
		goals.add_child(panel(v, Vector2(20, 12)))


func set_keys(list: Array) -> void:
	var sig := str(list)
	if sig == _keys_sig:
		return
	_keys_sig = sig
	for c in keys.get_children():
		c.queue_free()
	for k: Array in list:
		var r := row(14)
		r.add_child(key(k[0], 22))
		r.add_child(label(k[1], 25, TEXT))
		var p := panel(r, Vector2(16, 9))
		p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		keys.add_child(p)


func set_prompt(text: String, with_key: bool) -> void:
	prompt.visible = text != ""
	prompt_text.text = text
	prompt_key.get_parent().visible = with_key


func toast(text: String, color := TEXT) -> void:
	for c in toasts.get_children():
		if c.has_meta("text") and c.get_meta("text") == text:
			return
	while toasts.get_child_count() > 2:
		var old := toasts.get_child(0)
		toasts.remove_child(old)
		old.queue_free()
	var p := panel(label(text, 28, color, true), Vector2(24, 11))
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.set_meta("text", text)
	toasts.add_child(p)
	p.modulate.a = 0.0
	var t := p.create_tween()
	t.tween_property(p, "modulate:a", 1.0, 0.15)
	t.tween_interval(2.8)
	t.tween_property(p, "modulate:a", 0.0, 0.35)
	t.tween_callback(p.queue_free)


## Große Meldung, wenn ein Stationsteil fertig oder etwas gekauft ist
func show_banner(head: String, text: String) -> void:
	if is_instance_valid(banner):
		banner.queue_free()
	var v := column(6)
	var a := label(head, 44, VIOLET, true)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(a)
	var b := label(text, 28, TEXT)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.visible = text != ""
	v.add_child(b)
	banner = panel(v, Vector2(44, 20))
	play.add_child(place(banner, 0.5, 0.0, Vector2(0, 395)))
	banner.modulate.a = 0.0
	var t := banner.create_tween()
	t.tween_property(banner, "modulate:a", 1.0, 0.2)
	t.tween_interval(5.0)
	t.tween_property(banner, "modulate:a", 0.0, 0.5)
	t.tween_callback(banner.queue_free)


func pulse_money() -> void:
	money_box.pivot_offset = money_box.size * Vector2(1, 0)
	var t := money_box.create_tween()
	t.tween_property(money_box, "scale", Vector2.ONE * 1.12, 0.07)
	t.tween_property(money_box, "scale", Vector2.ONE, 0.18)


# ---------- Fenster ----------

func close() -> void:
	if window != null:
		window.queue_free()
		window = null
	window_id = ""
	play.modulate.a = 1.0


func _open(id: String, content: Control, dim := 0.72, centered := true) -> void:
	close()
	window_id = id
	play.modulate.a = 0.0              # immer nur ein Fenster: die Anzeige dahinter verschwindet
	window = Control.new()
	window.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.12, dim)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	window.add_child(bg)
	if centered:
		var p := panel(content, Vector2(54, 40))
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		window.add_child(place(p, 0.5, 0.5))
	else:
		window.add_child(content)
	root.add_child(window)
	root.move_child(fade, -1)
	window.modulate.a = 0.0
	window.create_tween().tween_property(window, "modulate:a", 1.0, 0.14)


func open_title(has_save: bool) -> void:
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.02, 0.03, 0.12, 0.92), Color(0.02, 0.03, 0.12, 0.75), Color(0.02, 0.03, 0.12, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	var shade := TextureRect.new()
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.anchor_bottom = 1.0
	shade.anchor_right = 0.58
	holder.add_child(shade)
	var v := column(16)
	var name := column(-34)
	v.add_child(name)
	for l: String in ["STEAL", "THE EARTH"]:
		var t := label(l, 128, VIOLET if l == "STEAL" else TEXT)
		t.add_theme_font_override("font", title_font)
		outlined(t, 20)
		name.add_child(t)
	v.add_child(outlined(caps(T.t("title_sub"), 22, SOFT)))
	var gap := Control.new()
	gap.custom_minimum_size.y = 26
	v.add_child(gap)
	var list := [["continue", "play"], ["new_game", "new"]] if has_save else [["play", "play"]]
	list.append_array([["example", "example"], ["settings", "settings"], ["quit", "quit"]])
	for i in list.size():
		var b := button(T.t(list[i][0]), list[i][1], null, i == 0, 34 if i == 0 else 28)
		b.custom_minimum_size.x = 420
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(b)
	holder.add_child(place(v, 0.0, 0.5, Vector2(110, 0)))
	_open("title", holder, 0.0, false)


func open_confirm() -> void:
	var v := column(26)
	v.add_child(label(T.t("new_sure"), 32, TEXT, true))
	var r := row(18)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(button(T.t("cancel"), "title", null, true))
	r.add_child(button(T.t("yes_new"), "new_yes"))
	v.add_child(r)
	_open("confirm", v)


func open_pause() -> void:
	var v := column(16)
	var h := label(T.t("pause"), 52, VIOLET, true)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	for b: Array in [["resume", "close"], ["settings", "settings"], ["report", "report"], ["menu", "menu"], ["quit", "quit"]]:
		var x := button(T.t(b[0]), b[1], null, b[0] == "resume")
		x.custom_minimum_size.x = 460
		v.add_child(x)
	_open("pause", v)


func open_settings(set: Dictionary) -> void:
	var v := column(18)
	var h := label(T.t("settings"), 48, VIOLET, true)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	for s: Array in [["vol", 0.0, 1.0], ["music", 0.0, 1.0], ["mouse", 0.2, 3.0], ["fov", 60.0, 95.0]]:
		var r := row(24)
		var l := label(T.t(s[0]), 28)
		l.custom_minimum_size.x = 260
		r.add_child(l)
		var sl := HSlider.new()
		sl.min_value = s[1]
		sl.max_value = s[2]
		sl.step = (s[2] - s[1]) / 40.0
		sl.value = set[s[0]]
		sl.custom_minimum_size = Vector2(420, 40)
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sl.add_theme_stylebox_override("slider", box(Color(0.35, 0.4, 0.6, 0.6), Color.TRANSPARENT, Vector2(0, 5), 0))
		sl.add_theme_stylebox_override("grabber_area", box(VIOLET, Color.TRANSPARENT, Vector2(0, 5), 0))
		sl.add_theme_stylebox_override("grabber_area_highlight", box(Color("#d6a6ff"), Color.TRANSPARENT, Vector2(0, 5), 0))
		var name: String = s[0]
		sl.value_changed.connect(func(x: float) -> void: action.emit("set", [name, x]))
		r.add_child(sl)
		v.add_child(r)
	for s: Array in [["full", T.t("on") if set.full else T.t("off")], ["quality", T.t("q_%d" % set.quality)], ["language", "Deutsch" if T.lang == "de" else "English"]]:
		var r := row(24)
		var l := label(T.t(s[0]), 28)
		l.custom_minimum_size.x = 260
		r.add_child(l)
		var b := button(s[1], "toggle", s[0])
		b.custom_minimum_size.x = 420
		r.add_child(b)
		v.add_child(r)
	v.add_child(button(T.t("back"), "back", null, true))
	_open("settings", v)


## Ein Fenster mit drei Seiten: buy, up, tree
func open_shop(s: GameState, tab := "buy") -> void:
	var v := column(16)
	v.custom_minimum_size = Vector2(1640, 880)
	var head := row(12)
	for id: String in ["buy", "up", "tree"]:
		var n := _news(s, id)
		var b := button(T.t("tab_" + id) + (" (%d)" % n if n > 0 else ""), "tab", id, id == tab, 32)
		b.custom_minimum_size.x = 250
		head.add_child(b)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	head.add_child(label("%s €" % T.num(floorf(s.money + 0.001)), 48, VIOLET, true))
	var x := button("X", "close", null, false, 30)
	head.add_child(x)
	v.add_child(head)
	v.add_child(label(T.t({"buy": "shop_sub", "up": "up_sub", "tree": "tree_sub"}[tab]), 26, SOFT))
	match tab:
		"buy": _page_buy(v, s)
		"up": _page_up(v, s)
		"tree": _page_tree(v, s)
	_open("shop", v)
	window.set_meta("tab", tab)


## Wie viel kann man auf dieser Seite gerade tun?
func _news(s: GameState, tab: String) -> int:
	var n := 0
	match tab:
		"buy":
			for it: Dictionary in s.shop_items():
				if it.id != "refill" and s.money + 0.001 >= s.shop_price(it):
					n += 1
		"up":
			for u: Dictionary in Balance.UPGRADES:
				if s.unlocked.has(u.tech) and s.level(u.id) < u.max and s.money + 0.001 >= s.up_price(u):
					n += 1
		"tree":
			for t: Dictionary in Balance.TECH:
				if s.tech_state(t.id) == "ready":
					n += 1
	return n


func _grid(v: VBoxContainer, columns := 2) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 14)
	v.add_child(g)
	return g


func _card(pic: String, title: String, text: String, bright := true, small := false) -> Array:
	var r := row(20)
	r.add_child(picture(pic, 88 if small else 112))
	var t := column(0 if small else 4)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.add_child(label(title, 27 if small else 31, TEXT, true))
	var d := label(text, 21 if small else 23, SOFT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_child(d)
	r.add_child(t)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(810, 112 if small else 140)
	p.add_theme_stylebox_override("panel", box(Color(0.10, 0.09, 0.25, 0.95) if bright else Color(0.06, 0.07, 0.17, 0.9), Color(0.75, 0.48, 1.0, 0.55 if bright else 0.2), Vector2(18, 5 if small else 12)))
	p.add_child(r)
	return [p, r, t]


func _pay(price: float, s: GameState, id: String, arg: String) -> Button:
	var ok := s.money + 0.001 >= price
	var b := button("%s €" % T.num(price) if ok else T.t("shop_need") % ceili(price - s.money), id, arg, ok, 28)
	b.disabled = not ok
	b.custom_minimum_size.x = 190
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


func _page_buy(v: VBoxContainer, s: GameState) -> void:
	var items := s.shop_items()
	if items.is_empty():
		v.add_child(label(T.t("shop_empty"), 30, TEXT))
	var g := _grid(v)
	for it: Dictionary in items:
		var price := s.shop_price(it)
		var c := _card(it.id, T.t("i_" + it.id), T.t("i_%s_d" % it.id), s.money + 0.001 >= price)
		c[1].add_child(_pay(price, s, "buy", it.id))
		g.add_child(c[0])
	if s.unlocked.has("belt"):
		v.add_child(label(T.t("shop_build"), 26, SOFT))
	elif items.size() < 3:
		v.add_child(label(T.t("shop_empty"), 26, SOFT))


static func effect_text(u: Dictionary, lvl: int) -> String:
	if u.id == "reach":
		return "+%s m" % T.num(u.step * lvl, 1)
	return ("-%d %%" if u.id in ["speed", "cheap"] else "+%d %%") % roundi(u.step * lvl * 100.0)


func _page_up(v: VBoxContainer, s: GameState) -> void:
	var g := _grid(v)
	var any := false
	for u: Dictionary in Balance.UPGRADES:
		if not s.unlocked.has(u.tech):
			continue
		any = true
		var lvl := s.level(u.id)
		var full: bool = lvl >= u.max
		var price := s.up_price(u)
		var c := _card(u.id, T.t("u_" + u.id), T.t("u_%s_d" % u.id), not full and s.money + 0.001 >= price, true)
		var line := row(7)
		for i: int in u.max:
			var pip := ColorRect.new()
			pip.custom_minimum_size = Vector2(26, 9)
			pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pip.color = VIOLET if i < lvl else Color(0.35, 0.4, 0.6, 0.5)
			line.add_child(pip)
		var txt := T.t("up_now") % effect_text(u, lvl)
		if not full:
			txt += ", " + T.t("up_next") % effect_text(u, lvl + 1)
		line.add_child(label("  " + txt, 21, DIM))
		c[2].add_child(line)
		if full:
			var l := label(T.t("up_max"), 26, VIOLET, true)
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			c[1].add_child(l)
		else:
			c[1].add_child(_pay(price, s, "up", u.id))
		g.add_child(c[0])
	if not any:
		v.add_child(label(T.t("up_empty"), 30, TEXT))


func _page_tree(v: VBoxContainer, s: GameState) -> void:
	tree_info = label(T.t("tree_hint"), 26, TEXT)
	tree_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tree_info.custom_minimum_size = Vector2(1600, 72)
	tree_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var t := TechTree.new()
	t.setup(self, s)
	v.add_child(t)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(0.07, 0.07, 0.2, 0.9), Color(0.75, 0.48, 1.0, 0.3), Vector2(22, 6)))
	p.add_child(tree_info)
	v.add_child(p)


func tell_tech(t: Dictionary, s: GameState) -> void:
	var out := "%s: %s " % [T.t("i_" + t.id), T.t("i_%s_d" % t.id)]
	match t.kind:
		"buy":
			for it: Dictionary in Balance.SHOP:
				if it.id == t.id and not s.has(t.id):
					out += T.t("tree_do_buy") % s.shop_price(it)
		"build": out += T.t("tree_do_build") % s.factory.price(t.id)
		"up": out += T.t("tree_do_up")
	if s.tech_state(t.id) == "locked":
		var need: PackedStringArray = []
		for a: String in t.after:
			if not s.unlocked.has(a):
				need.append(T.t("i_" + a))
		out += " " + T.t("tree_needs") % T.t("and").join(need)
	tree_info.text = out


func open_end(s: GameState, second := false) -> void:
	var v := column(22)
	var h := label(T.t("end2" if second else "end"), 50, VIOLET, true)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	var d := label(T.t("end2_text" if second else "end_text"), 28, TEXT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 860
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(d)
	var r := row(20)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	for x: Array in [["end_time", "%d:%02d" % [floori(s.time / 60.0), int(s.time) % 60]], ["end_dug", "%s %%" % T.num(s.share() * 100.0, 4)], ["end_money", "%s €" % T.num(s.earned)]]:
		var c := column(2)
		for l: Label in [caps(T.t(x[0]), 21, DIM), label(x[1], 38, TEXT, true)]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c.add_child(l)
		c.custom_minimum_size.x = 260
		r.add_child(c)
	v.add_child(r)
	var bs := row(18)
	bs.alignment = BoxContainer.ALIGNMENT_CENTER
	bs.add_child(button(T.t("resume"), "close", null, true, 32))
	bs.add_child(button(T.t("quit"), "quit", null, false, 32))
	v.add_child(bs)
	_open("end2" if second else "end", v)
