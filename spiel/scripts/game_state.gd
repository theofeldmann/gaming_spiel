class_name GameState
extends RefCounted
## Der komplette Spielstand mit allen Regeln, ohne Anzeige.
## Anzeige und Töne hören nur auf "event". So lässt sich später ein Mehrspieler-Modus
## anbauen, und tools/sim.gd kann das Spiel ohne Bild durchspielen.

signal event(kind: String, data: Dictionary)

const VERSION := 2

var grid := PlanetGrid.new()
var time := 0.0
var money := 0.0
var carry := empty_load()
var owned := {}
var unlocked := {"bag": true}           # im Skilltree freigeschaltet
var ups := {}                          # Upgrade -> Stufe
var factory := Factory.new(self)
var driving := false                   # sitzt im Minibagger
var digger_at := [0.0, 0.0, 0.0]       # wo er geparkt ist
var ended2 := false                    # Schluss der Testversion 2 gesehen
var digger_dir: Vector3:
	get: return Vector3(digger_at[0], digger_at[1], digger_at[2])
	set(v): digger_at = [v.x, v.y, v.z]
var crackers := 0
var hq_dir := Vector3.ZERO
var hq_yaw := Vector3.ZERO
var hq_cells := {}                     # unter der Zentrale wird nicht gegraben
var loose: Array = []                  # Brocken nach einem Böller: {"d": [x, y, z], "mat": , "n": }
var capsule: Array = []                # Ladungen, die noch in der Rampe liegen
var flights: Array = []                # {"t": Restzeit, "loads": [...]}
var installed := empty_load()
var loot := empty_load()
var shell: Array = []                  # Reihenfolge der eingebauten Mengen für die Außenhaut
var part := 0
var part_done := empty_load()
var press_clay := 0.0
var press_bricks := 0.0
var press_timer := 0.0
var order := {}
var order_next := 0
var order_wait := Balance.ORDER_FIRST
var house_dir := Vector3.UP
var house_cells := PackedInt32Array()
var keep := {}                         # Felder, die frei bleiben (Winde), wird nicht gespeichert
var hooks := [false, false, false, false]
var lift := 0.0
var house_gone := false
var taken := {}                        # eingepackte Bäume und Blumen
var ended := false                     # Schlusskarte schon gesehen
var milestones := {}                   # Name -> Spielzeit
var by_hand := 0.0                     # von Hand abgetragene Einheiten
var by_machine := 0.0
var earned := 0.0


static func empty_load() -> Dictionary:
	var d := {}
	for m: String in Balance.MATS:
		d[m] = 0.0
	return d


func has(id: String) -> bool:
	return owned.has(id)


func has_part(id: String) -> bool:
	for i in part:
		if Balance.PARTS[i].id == id:
			return true
	return false


func mark(id: String) -> void:
	if not milestones.has(id):
		milestones[id] = snappedf(time, 0.1)
		event.emit("milestone", {"id": id})


# ---------- Abbauen ----------

func tool_id() -> String:
	if driving:
		return "digger"
	return "hammer" if has("hammer") else ("spade" if has("spade") else "spoon")


## Werkzeug samt Upgrades
func tool() -> Dictionary:
	var t: Dictionary = Balance.TOOLS[tool_id()]
	return {"units": t.units * (1.0 + effect("power")) * (1.0 + effect("wide")), "time": t.time * (1.0 - effect("speed")), "depth": t.depth,
		"wide": maxi(t.get("wide", 1), 2 if level("wide") > 1 else 1)}


func level(id: String) -> int:
	return int(ups.get(id, 0))


func effect(id: String) -> float:
	for u: Dictionary in Balance.UPGRADES:
		if u.id == id:
			return u.step * level(id)
	return 0.0


func discount() -> float:
	return 1.0 - effect("cheap")


func price(m: String) -> float:
	return Balance.PRICE[m] * (1.0 + effect("price") + (Balance.STORE_BONUS if has_part("store") else 0.0))


func capacity() -> float:
	var k := 1.0 + effect("room")
	if driving:
		return roundf(Balance.CAPACITY.digger * k)
	for id: String in ["barrow", "bag"]:
		if has(id):
			return roundf(Balance.CAPACITY[id] * k)
	return Balance.CAPACITY["pockets"]


func carried() -> float:
	var v := 0.0
	for m: String in carry:
		v += carry[m]
	return v


func free_space() -> float:
	return maxf(0.0, capacity() - carried())


## Ist hier schon alles weg, nimm das nächste Feld daneben, an dem noch etwas zu holen ist.
## So trifft man auch die Wand, wenn man unten in der Grube steht.
func reachable(t: int, d: Vector3) -> int:
	var depth: float = Balance.TOOLS[tool_id()].depth - 0.02
	if grid.dug[t] < depth and can_dig(t):
		return t
	var best := t
	var near := 2.3
	for y in [-1, 0, 1]:
		for x in [-1, 0, 1]:
			var n := grid.neighbour(t, x, y)
			if grid.dug[n] < depth and can_dig(n):
				var dist := PlanetGrid.cell_dir(n).angle_to(d) * Balance.RADIUS
				if dist < near:
					near = dist
					best = n
	return best


func can_dig(t: int) -> bool:
	return not (grid.is_water(t) or grid.blocked.has(t) or hq_cells.has(t) or factory.b.has(t))


## Ein Stich. Gibt zurück, was dabei herauskam, oder warum es nicht ging.
func dig(t: int) -> Dictionary:
	var tool := tool()
	if grid.is_water(t):
		return {"fail": "water"}
	if grid.blocked.has(t):
		return {"fail": "blocked"}
	if hq_cells.has(t):
		return {"fail": "hq"}
	if factory.b.has(t):
		return {"fail": "building"}
	if free_space() < 0.01:
		return {"fail": "full"}
	if grid.dug[t] >= tool.depth - 0.001:
		return {"fail": "clay" if tool.depth <= Balance.SOIL_DEPTH else ("stone" if tool.depth <= Balance.TOP_DEPTH else "ore")}
	var got := _take_around(t, minf(tool.units, free_space()), tool.depth, tool.wide)
	for m: String in got:
		by_hand += got[m]
		carry[m] += got[m]
	mark("first_dig")
	if got.l > 0.0:
		mark("first_clay")
	if got.s > 0.0:
		mark("first_stone")
	after_dig(t)
	event.emit("dug", got.merged({"cell": t}))
	return got


func _take_around(t: int, amount: float, depth: float, wide := 1) -> Dictionary:
	var got := empty_load()
	var left := amount
	var center := Balance.BRUSH_CENTER if wide < 2 else 0.24
	left -= take(t, amount * center, depth, got)
	var around := grid.neighbours4(t)
	if wide > 1:                       # breite Schaufel: alle acht Felder rundherum
		for y: int in [-1, 1]:
			for x: int in [-1, 1]:
				around.append(grid.neighbour(grid.neighbour(t, 0, y), x, 0))
	for n in around:
		left -= take(n, amount * (1.0 - center) / around.size(), depth, got)
	if left > 0.0001:
		left -= take(t, left, depth, got)
	for n in around:
		if left > 0.0001:
			left -= take(n, left, depth, got)
	return got


func take(t: int, amount: float, depth: float, got: Dictionary) -> float:
	if not can_dig(t):
		return 0.0
	var from := grid.dug[t]
	var to := minf(depth, from + amount / Balance.UNITS_PER_M)
	if to <= from:
		return 0.0
	var soil := maxf(0.0, minf(to, Balance.SOIL_DEPTH) - from) * Balance.UNITS_PER_M
	var stone := maxf(0.0, to - maxf(from, Balance.TOP_DEPTH)) * Balance.UNITS_PER_M
	var all := (to - from) * Balance.UNITS_PER_M
	got.e += soil
	got.s += stone
	got.l += all - soil - stone
	grid.set_dug(t, to)
	return all


func after_dig(t: int) -> void:
	# Kein Restesuchen: Ist ein Gebiet fast leer, holt die Station den Rest.
	var z := PlanetGrid.zone_of(t)
	var share := grid.zone_share(z)
	if share >= Balance.ZONE_DONE and share < 0.9999:
		var got := empty_load()
		for c in grid.zone_cells(z):
			take(c, 999.0, Balance.TOP_DEPTH, got)
		var sum := 0.0
		for m: String in got:
			loot[m] += got[m]
			sum += got[m]
			by_machine += got[m]
			_earn(got[m] * price(m))
		if sum > 0.01:                 # unter Gebäuden bleibt etwas stehen, das zählt nicht noch einmal
			event.emit("zone", {"zone": z})


## Ein Böller reißt ein Loch. Zurück kommt, was herumfliegt; aufsammeln muss man es selbst.
func explode(d: Vector3) -> Dictionary:
	var got := empty_load()
	var seen := {}
	var queue: Array[int] = [PlanetGrid.cell_at(d)]
	while not queue.is_empty():
		var t: int = queue.pop_back()
		if seen.has(t):
			continue
		seen[t] = true
		var dist := PlanetGrid.cell_dir(t).angle_to(d) * Balance.RADIUS
		if dist > Balance.CRACKER_RADIUS:
			continue
		var depth := Balance.CRACKER_DEPTH * (1.0 - 0.6 * dist / Balance.CRACKER_RADIUS)
		take(t, depth * Balance.UNITS_PER_M, Balance.STONE_DEPTH if has("hammer") else Balance.TOP_DEPTH, got)
		for n in grid.neighbours4(t):
			queue.append(n)
	for m: String in got:
		by_hand += got[m]
	mark("first_cracker")
	after_dig(PlanetGrid.cell_at(d))
	return got


## Hebt lose Brocken auf, solange Platz ist. Gibt zurück, wie viel mitging.
func pick_up(mat: String, n: float) -> float:
	var take := minf(n, free_space())
	carry[mat] += take
	return take


## Zu viele Brocken liegen herum? Dann holt die Station die ältesten.
func add_loose(d: Vector3, mat: String, n: float) -> void:
	loose.append({"d": [d.x, d.y, d.z], "mat": mat, "n": n})
	while loose.size() > 160:
		var old: Dictionary = loose.pop_front()
		loot[old.mat] += old.n
		_earn(old.n * price(old.mat))


# ---------- Zentrale ----------

func place_hq(d: Vector3, front: Vector3) -> void:
	hq_dir = d
	hq_yaw = front
	hq_cells = {}
	for t in cells_near(d, Balance.HQ_RADIUS):
		hq_cells[t] = true
	factory.wake()


func cells_near(d: Vector3, radius: float) -> Array[int]:
	var out: Array[int] = []
	var seen := {}
	var queue: Array[int] = [PlanetGrid.cell_at(d)]
	while not queue.is_empty():
		var t: int = queue.pop_back()
		if seen.has(t):
			continue
		seen[t] = true
		if PlanetGrid.cell_dir(t).angle_to(d) * Balance.RADIUS > radius and out.size() > 0:
			continue
		out.append(t)
		for n in grid.neighbours4(t):
			queue.append(n)
	return out


func capsule_fill() -> float:
	var s := 0.0
	for l: Dictionary in capsule:
		for m: String in Balance.MATS:
			s += l.get(m, 0.0)
	return s


func capsule_free() -> float:
	return INF if has_part("door") else maxf(0.0, Balance.CAPSULE - capsule_fill())


func sell_value() -> float:
	var v := 0.0
	for m: String in carry:
		v += carry[m] * price(m)
	if not order.is_empty():
		v += minf(carry[order.mat], order.left) * price(order.mat) * (Balance.ORDER_FACTOR - 1.0)
	return v


## Lieferung auf eine laufende Bestellung anrechnen. Gibt das Geld zurück, das es extra gibt.
func order_bonus(m: String, n: float) -> float:
	if order.is_empty() or order.mat != m or n <= 0.0:
		return 0.0
	var k := minf(n, order.left)
	var v := k * price(m) * (Balance.ORDER_FACTOR - 1.0)
	order.left -= k
	if order.left < 0.01:
		mark("first_order")
		event.emit("order_done", {"id": order.id})
		order = {}
		order_wait = Balance.ORDER_PAUSE
	return v


## Beute in den Tresor: sofort Geld vom Hehler.
func sell() -> float:
	var room := capsule_free()
	if carried() < 0.01:
		return -1.0
	if room < 0.01:
		return -2.0
	var load := empty_load().merged({"kind": "loot"})
	var got := 0.0
	for m: String in ["b", "k", "z", "s", "l", "e"]:
		var n := minf(carry[m], room)
		if n <= 0.0:
			continue
		room -= n
		carry[m] -= n
		load[m] = n
		got += n * price(m) + order_bonus(m, n)
	_clean_carry()
	capsule.append(load)
	_earn(got)
	mark("first_sale")
	event.emit("sold", {"money": got})
	_loaded()
	return got


func shell_units() -> float:
	var v := 0.0
	for m: String in installed:
		v += installed[m]
	return v


func current_part() -> Dictionary:
	return Balance.PARTS[part] if part < Balance.PARTS.size() else {}


## Was für den aktuellen Stationsteil noch fehlt, ohne das, was schon unterwegs ist
## with_ramps: auch abziehen, was schon in den Rampen liegt
func missing(_with_ramps := true) -> Dictionary:
	var out := empty_load()
	if current_part().is_empty():
		return out
	for m: String in out:
		out[m] = float(current_part().need.get(m, 0.0)) - part_done[m]
	var pending: Array = capsule.duplicate()
	for f: Dictionary in flights:
		pending.append_array(f.loads)
	for l: Dictionary in pending:
		if l.kind == "build":
			for m: String in out:
				out[m] -= l.get(m, 0.0)
	for t: int in factory.b:
		if factory.b[t].id == "ramp":
			for m: String in out:
				out[m] -= factory.b[t].load.get("build_" + m, 0.0)
	for m: String in out:
		out[m] = maxf(0.0, out[m])
	return out


func build_amount() -> float:
	var need := missing()
	var s := 0.0
	for m: String in need:
		s += minf(need[m], carry[m])
	return s


## Fest einbauen: bringt kein Geld, aber neue Stationsteile.
func build() -> float:
	var room := capsule_free()
	var need := missing()
	if carried() < 0.01:
		return -1.0
	if build_amount() < 0.01:
		return -3.0
	if room < 0.01:
		return -2.0
	var load := empty_load().merged({"kind": "build"})
	var sum := 0.0
	for m: String in Balance.MATS:
		var n := minf(minf(carry[m], need[m]), room)
		carry[m] -= n
		room -= n
		load[m] = n
		sum += n
	_clean_carry()
	capsule.append(load)
	mark("first_build")
	event.emit("built", {"n": sum})
	_loaded()
	return sum


func _loaded() -> void:
	if has_part("door"):
		launch()


func launch() -> bool:
	if capsule_fill() < 0.01:
		return false
	flights.append({"t": Balance.FLIGHT_TIME, "loads": capsule})
	capsule = []
	mark("first_launch")
	event.emit("launched", {"time": Balance.FLIGHT_TIME})
	return true


func _arrive(loads: Array) -> void:
	for l: Dictionary in loads:
		for m: String in Balance.MATS:
			if l.get(m, 0.0) <= 0.0:
				continue
			if l.kind == "loot":
				loot[m] += l[m]
			else:
				installed[m] += l[m]
				part_done[m] += l[m]
				shell.append([m, l[m]])
	event.emit("arrived", {})
	_check_part()


func _check_part() -> void:
	var p := current_part()
	if p.is_empty():
		return
	for m: String in p.need:
		if part_done[m] < p.need[m] - 0.01:
			return
	part += 1
	part_done = empty_load()
	mark("part_" + p.id)
	event.emit("part", {"id": p.id})
	if p.id == "door" and not capsule.is_empty():
		launch()


func _clean_carry() -> void:
	for m: String in carry:
		if carry[m] < 0.01:
			carry[m] = 0.0


func _earn(v: float) -> void:
	money += v
	earned += v


func bonus(v: float) -> void:
	_earn(v)


# ---------- Laden ----------

func shop_items() -> Array:
	var out: Array = []
	for it: Dictionary in Balance.SHOP:
		var open: bool = has(it.after) if it.has("after") else unlocked.has(it.id)
		if open and (it.get("repeat", false) or not has(it.id)):
			out.append(it)
	return out


func shop_price(it: Dictionary) -> float:
	return roundf(it.price * discount())


func buy(id: String) -> bool:
	for it: Dictionary in shop_items():
		if it.id == id and money + 0.001 >= shop_price(it):
			money = maxf(0.0, money - shop_price(it))
			if it.get("repeat", false):
				crackers += Balance.CRACKERS_REFILL
			else:
				owned[id] = true
				if id == "cracker":
					crackers = Balance.CRACKERS_START
				if id == "hammer":
					factory.wake()
				mark("buy_" + id)
			event.emit("bought", {"id": id})
			return true
	return false


# ---------- Skilltree und Upgrades ----------

static func tech(id: String) -> Dictionary:
	for t: Dictionary in Balance.TECH:
		if t.id == id:
			return t
	return {}


## "open" = freigeschaltet, "ready" = jetzt freischaltbar, "poor" = nur das Geld fehlt, "locked" = Vorgänger fehlt, "later" = nächstes Kapitel
func tech_state(id: String) -> String:
	var t := tech(id)
	if unlocked.has(id):
		return "open"
	if t.kind == "later":
		return "later"
	for a: String in t.after:
		if not unlocked.has(a):
			return "locked"
	return "ready" if money + 0.001 >= t.cost else "poor"


func unlock(id: String) -> bool:
	if tech_state(id) != "ready":
		return false
	money = maxf(0.0, money - tech(id).cost)
	unlocked[id] = true
	mark("tech_" + id)
	event.emit("tech", {"id": id})
	return true


func up_price(u: Dictionary) -> float:
	return roundf(u.cost * pow(u.grow, level(u.id)) * discount())


func upgrade(id: String) -> bool:
	for u: Dictionary in Balance.UPGRADES:
		if u.id == id and unlocked.has(u.tech) and level(id) < u.max and money + 0.001 >= up_price(u):
			money = maxf(0.0, money - up_price(u))
			ups[id] = level(id) + 1
			mark("up_%s_%d" % [id, ups[id]])
			event.emit("upgraded", {"id": id, "level": ups[id]})
			return true
	return false


# ---------- Ziegelpresse ----------

func press_fill() -> float:
	var n: float = carry.l
	if n < 0.01:
		return 0.0
	press_clay += n
	carry.l = 0.0
	event.emit("press_fill", {"n": n})
	return n


func press_take() -> float:
	var n := minf(floorf(press_bricks + 0.001), floorf(free_space() + 0.001))
	if n < 0.99:
		return 0.0
	press_bricks -= n
	carry.z += n
	mark("first_brick")
	event.emit("press_take", {"n": n})
	return n


## Eine Kurbeldrehung = ein Ziegel sofort
func press_crank() -> bool:
	if press_clay < Balance.CLAY_PER_BRICK - 0.001:
		return false
	_make_brick()
	return true


func _make_brick() -> void:
	press_clay = maxf(0.0, press_clay - Balance.CLAY_PER_BRICK)
	press_bricks += 1.0
	press_timer = 0.0
	event.emit("brick", {})


# ---------- Gartenhaus ----------

func house_open() -> bool:
	return has_part("guest") and not house_gone


func house_dug() -> int:
	var n := 0
	for t in house_cells:
		if grid.dug[t] >= Balance.HOUSE_DEPTH - 0.02:
			n += 1
	return n


func house_step() -> String:
	if house_gone:
		return "gone"
	if not house_open():
		return "idle"
	if house_dug() < house_cells.size():
		return "dig"
	if hooks.has(false):
		return "hook"
	return "lift"


func hook(i: int) -> bool:
	if house_step() != "hook" or hooks[i]:
		return false
	hooks[i] = true
	event.emit("hook", {"i": i})
	return true


func crank(delta: float) -> void:
	if house_step() != "lift":
		return
	mark("house_lift")
	lift = minf(1.0, lift + delta / Balance.HOUSE_LIFT_TIME)
	if lift >= 1.0:
		house_gone = true
		for t: int in cells_near(house_dir, 0.1):
			grid.blocked.erase(t)
		factory.wake()
		mark("house_gone")
		event.emit("house_gone", {})


# ---------- Zeit ----------

func tick(delta: float) -> void:
	time += delta
	factory.tick(delta)
	for f: Dictionary in flights.duplicate():
		f.t -= delta
		if f.t <= 0.0:
			flights.erase(f)
			_arrive(f.loads)
	if has("press") and press_clay >= Balance.CLAY_PER_BRICK - 0.001:
		press_timer += delta
		if press_timer >= Balance.PRESS_AUTO:
			_make_brick()
	if has_part("antenna") and order.is_empty():
		order_wait -= delta
		if order_wait <= 0.0:
			_next_order()


func _next_order() -> void:
	for k in Balance.ORDERS.size():
		var o: Dictionary = Balance.ORDERS[(order_next + k) % Balance.ORDERS.size()]
		if o.after == "" or has(o.after) or milestones.has("built_" + o.after):
			order = {"id": o.id, "mat": o.mat, "n": o.n, "left": o.n}
			order_next = (order_next + k + 1) % Balance.ORDERS.size()
			event.emit("order_new", {"id": o.id})
			return


# ---------- Zahlen für die Anzeige ----------

func share() -> float:
	return grid.units / (6.0 * Balance.N * Balance.N * Balance.LAYERS * Balance.TOP_DEPTH * Balance.UNITS_PER_M)


static func tons_left(units: float) -> String:
	var per := float(Balance.EARTH_KILOTONS) / (6.0 * Balance.N * Balance.N * Balance.LAYERS * Balance.TOP_DEPTH * Balance.UNITS_PER_M)
	if units <= 0.0:
		return str(Balance.EARTH_KILOTONS) + "000"
	var low := int(fposmod(units * 7919.0, 1000.0))
	return str(Balance.EARTH_KILOTONS - int(units * per) - 1) + str(low).pad_zeros(3)


# ---------- Speichern ----------

const FIELDS := ["time", "money", "carry", "owned", "unlocked", "ups", "crackers", "capsule", "flights", "installed", "loot", "shell", "part", "part_done",
	"press_clay", "press_bricks", "order", "order_next", "order_wait", "hooks", "lift", "house_gone", "taken", "loose", "ended", "ended2", "digger_at", "milestones", "by_hand", "by_machine", "earned"]


func to_dict() -> Dictionary:
	var d := {"version": VERSION, "ground": grid.to_save(),
		"factory": factory.to_list(), "hq": [hq_dir.x, hq_dir.y, hq_dir.z, hq_yaw.x, hq_yaw.y, hq_yaw.z]}
	for f: String in FIELDS:
		d[f] = get(f)
	return d


## Alte Stände: fehlende Einträge behalten einfach ihren Startwert.
func from_dict(d: Dictionary) -> void:
	for f: String in FIELDS:
		if not d.has(f):
			continue
		var v: Variant = d[f]
		if get(f) is int:
			v = int(v)
		elif get(f) is Dictionary and f in ["carry", "installed", "loot", "part_done"]:
			v = (get(f) as Dictionary).merged(v, true)
		set(f, v)
	for m: Dictionary in [ups]:
		for k: String in m:
			m[k] = int(m[k])
	if int(d.get("version", 1)) < 2:   # Stand aus Testversion 1: Gekauftes ist im Skilltree schon frei
		for id: String in owned:
			_unlock_with_path(id)
	grid.from_save(d.get("ground", ""))
	factory.from_list(d.get("factory", []))
	var h: Array = d.get("hq", [])
	if h.size() == 6:
		place_hq(Vector3(h[0], h[1], h[2]), Vector3(h[3], h[4], h[5]))


func _unlock_with_path(id: String) -> void:
	var t := tech(id)
	if t.is_empty() or unlocked.has(id):
		return
	unlocked[id] = true
	for a: String in t.after:
		_unlock_with_path(a)
