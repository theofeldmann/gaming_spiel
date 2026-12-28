class_name Factory
extends RefCounted
## Die Fabrik des Spielers: Bänder, Maschinen und Roboter. Reine Regeln, ohne Bild.
## Jedes Gebäude steht auf genau einem Feld der Erde. Richtung 0 bis 3 zählt innerhalb der Würfelseite.

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
const MACHINES := ["autopress", "crusher", "mixer"]
const ROBOTS := ["robot1", "robot2"]

var s: GameState
var b := {}                            # Feld -> {"id", "dir", "paid", ...}
var made := {}                         # Material -> Einheiten, die Maschinen und Roboter geschafft haben
var income := 0.0                      # gleitender Verdienst der Rampen in Euro pro Minute
var supply := 0.0
var demand := 0.0
var _minute: Array = []                # [Zeit, Euro] der letzten 60 Sekunden
var _order: Array = []                 # Reihenfolge der Felder, damit Kisten sauber rücken


func _init(state: GameState) -> void:
	s = state


# ---------- Geometrie ----------

## Nachbarfeld in Fahrtrichtung. Über eine Würfelkante hinweg dreht sich die Richtung mit.
func step(t: int, dir: int) -> Array:
	var d := DIRS[dir]
	var n := s.grid.neighbour(t, d.x, d.y)
	if n == t + d.x + d.y * PlanetGrid.W:
		return [n, dir]
	for k in 4:
		if s.grid.neighbour(n, DIRS[k].x, DIRS[k].y) == t:
			return [n, (k + 2) % 4]
	return [n, dir]


## Richtung von einem Feld zu seinem Nachbarn, oder -1
func dir_to(t: int, n: int) -> int:
	for k in 4:
		if s.grid.neighbour(t, DIRS[k].x, DIRS[k].y) == n:
			return k
	return -1


## In welche Richtung (0 bis 3) schaut jemand, der von t aus nach front blickt?
func dir_of_view(t: int, front: Vector3) -> int:
	var c := PlanetGrid.cell_dir(t)
	var best := 0
	var top := -9.0
	for k in 4:
		var v := PlanetGrid.cell_dir(s.grid.neighbour(t, DIRS[k].x, DIRS[k].y)) - c
		var dot := v.normalized().dot(front)
		if dot > top:
			top = dot
			best = k
	return best


func range_cells(t: int, r: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for y in range(-r, r + 1):
		var row := t
		for i in absi(y):
			row = s.grid.neighbour(row, 0, signi(y))
		for x in range(-r, r + 1):
			var n := row
			for i in absi(x):
				n = s.grid.neighbour(n, signi(x), 0)
			if n != t and not out.has(n):
				out.append(n)
	return out


# ---------- Bauen ----------

func price(id: String) -> float:
	return roundf(Balance.BUILD[id].price * s.discount())


func can_place(t: int, id: String) -> String:
	if not s.unlocked.has(Balance.BUILD[id].tech):
		return "locked"
	if s.grid.is_water(t):
		return "water"
	if s.grid.blocked.has(t) or (not s.house_gone and (s.house_cells.has(t) or s.keep.has(t))):
		return "blocked"
	if s.hq_cells.has(t):
		return "hq"
	if b.has(t):
		return "taken"
	if s.has("digger") and not s.driving and s.digger_dir != Vector3.ZERO and Geo.dist(PlanetGrid.cell_dir(t), s.digger_dir) < 1.6:
		return "digger"
	if id in ROBOTS and robots() >= Balance.MAX_ROBOTS:
		return "robots"
	if s.money + 0.001 < price(id):
		return "money"
	return ""


func place(t: int, id: String, dir: int) -> bool:
	if can_place(t, id) != "":
		return false
	var cost := price(id)
	s.money = maxf(0.0, s.money - cost)
	b[t] = fresh(id, dir, cost)
	_order.clear()
	s.mark("built_" + id)
	s.event.emit("placed", {"cell": t, "id": id})
	return true


static func fresh(id: String, dir: int, paid: float) -> Dictionary:
	var x := {"id": id, "dir": dir, "paid": paid}
	match id:
		"belt", "splitter", "sorter":
			x.items = []
		"packer":
			x.stock = {}
			x.wait = 0.0
		"ramp":
			x.load = {}
			x.wait = 0.0
		"autopress", "crusher", "mixer":
			x.stock = {}
			x.out = {}
			x.work = 0.0
		"robot1", "robot2":
			x.hold = {}
			x.target = -1
			x.wait = 0.0
			x.empty = false
	if id == "sorter":
		x.mat = "l"
	if id == "splitter":
		x.turn = 0
	return x


## Richtung ändern, ohne neu zu bauen (Bänder ziehen)
func turn(t: int, dir: int) -> void:
	if b.has(t):
		b[t].dir = dir
		s.event.emit("placed", {"cell": t, "id": ""})


## Abreißen gibt das ganze Geld zurück. Was noch drin liegt, wird verkauft.
func remove(t: int) -> bool:
	if not b.has(t):
		return false
	var x: Dictionary = b[t]
	b.erase(t)
	_order.clear()
	s.money += x.paid
	var v := 0.0
	for it: Dictionary in x.get("items", []):
		v += it.n * s.price(it.m)
	if x.id == "ramp":                 # Kisten der Rampe sind schon bezahlt oder eingeplant: gleich losschicken
		_send(x)
	for box: String in ["stock", "out", "hold"]:
		for m: String in x.get(box, {}):
			var n: float = x[box][m]
			if x.id == "packer":       # deine Ladung bekommst du zurück, soweit Platz ist
				n -= s.pick_up(m, n)
			v += n * s.price(m)
	if v > 0.0:
		s.bonus(v)
	wake()
	s.event.emit("removed", {"cell": t, "id": x.id, "back": x.paid})
	return true


func robots() -> int:
	var n := 0
	for t: int in b:
		if b[t].id in ROBOTS:
			n += 1
	return n


# ---------- Ablauf ----------

func power() -> float:
	return 1.0 if demand <= supply else supply / demand


func speed(id: String) -> float:
	if id in ["belt", "splitter", "sorter"]:
		return Balance.BELT_SPEED * (1.0 + s.effect("beltspeed"))
	var k := power()
	if s.has_part("yard"):
		k *= 1.0 + Balance.YARD_BONUS
	return k * (1.0 + s.effect("robot" if id in ROBOTS else "machine"))


func tick(dt: float) -> void:
	supply = Balance.POWER_BASE
	demand = 0.0
	for t: int in b:
		var p: int = Balance.BUILD[b[t].id].get("power", 0)
		if p < 0:
			supply -= p
		else:
			demand += p
	if _order.size() != b.size():
		_order = _sorted()
	for t: int in _order:
		if not b.has(t):
			continue
		var x: Dictionary = b[t]
		match x.id:
			"belt", "splitter", "sorter":
				_belt(t, x, dt)
			"packer":
				_packer(t, x, dt)
			"ramp":
				_ramp(x, dt)
			"autopress", "crusher", "mixer":
				_machine(t, x, dt)
			"robot1", "robot2":
				_robot(t, x, dt)
	while not _minute.is_empty() and s.time - _minute[0][0] > 60.0:
		_minute.pop_front()
	income = 0.0
	for e: Array in _minute:
		income += e[1]


## Vom Ende her abarbeiten: erst rückt vorn etwas weg, dann rückt hinten nach
func _sorted() -> Array:
	var out: Array = []
	var seen := {}
	for t0: int in b:
		var path: Array = []
		var t := t0
		while b.has(t) and not seen.has(t):
			seen[t] = true
			path.append(t)
			t = step(t, b[t].dir)[0]
		path.reverse()
		out.append_array(path)
	return out


## Kiste an ein Nachbarfeld geben. dir = Fahrtrichtung beim Ankommen
func give(t: int, dir: int, m: String, n: float) -> bool:
	if not b.has(t):
		return false
	var x: Dictionary = b[t]
	match x.id:
		"belt", "splitter", "sorter":
			if x.id == "belt" and (dir + 2) % 4 == x.dir:
				return false           # von vorn nimmt ein Band nichts an
			var list: Array = x.items
			if list.size() >= 2 or (not list.is_empty() and list[-1].p < 0.5):
				return false
			if x.id != "belt" and not list.is_empty():
				return false
			list.append({"m": m, "n": n, "p": 0.0, "from": dir})
			return true
		"ramp":
			_deliver(x, m, n)
			return true
		"autopress", "crusher", "mixer":
			if (dir + 2) % 4 == x.dir:
				return false
			var fits: bool = x.stock.get(m, 0.0) + n <= Balance.MACHINE_ROOM + 0.01
			if not Balance.BUILD[x.id].in.has(m) or (not fits and not x.get("busy", false)):
				# Was die Maschine nicht braucht, läuft durch. So verstopft nie etwas.
				if _sum(x.out) + n > 2.0 * Balance.CRATE + 0.01:
					return false
				x.out[m] = x.out.get(m, 0.0) + n
				return true
			if not fits:
				return false
			x.stock[m] = x.stock.get(m, 0.0) + n
			return true
	return false


func _push(t: int, dir: int, m: String, n: float) -> bool:
	var to := step(t, dir)
	return give(to[0], to[1], m, n)


func _belt(t: int, x: Dictionary, dt: float) -> void:
	var list: Array = x.items
	var v := speed(x.id) * dt
	var limit := 1.0
	for i in list.size():
		list[i].p = minf(limit, list[i].p + v)
		limit = list[i].p - 0.5
	if list.is_empty() or list[0].p < 1.0:
		return
	var it: Dictionary = list[0]
	if x.id == "belt":
		if _push(t, x.dir, it.m, it.n):
			list.pop_front()
		return
	# Weiche: reihum. Sortierer: gewähltes Material geradeaus, alles andere zur Seite.
	var ways := [it.from, (it.from + 1) % 4, (it.from + 3) % 4]
	if x.id == "sorter":
		ways = [it.from] if it.m == x.mat else [(it.from + 1) % 4, (it.from + 3) % 4]
	for k in ways.size():
		var w: int = ways[(x.get("turn", 0) + k) % ways.size()]
		if _push(t, w, it.m, it.n):
			x.turn = (x.get("turn", 0) + k + 1) % ways.size()
			x.out_dir = w
			list.pop_front()
			return


func _packer(t: int, x: Dictionary, dt: float) -> void:
	x.wait -= dt
	if x.wait > 0.0:
		return
	for m: String in Balance.MATS:
		var have: float = x.stock.get(m, 0.0)
		if have > 0.01:
			var n := minf(Balance.CRATE, have)
			if _push(t, x.dir, m, n):
				x.stock[m] = have - n
				x.wait = 0.45 / speed("belt")
			return


func stock(x: Dictionary) -> float:
	return _sum(x.get("stock", {}))


static func _sum(box: Dictionary) -> float:
	var v := 0.0
	for m: String in box:
		v += box[m]
	return v


## Alles, was du trägst, in die Packstation kippen
func fill(t: int) -> float:
	if not b.has(t) or b[t].id != "packer":
		return 0.0
	var x: Dictionary = b[t]
	var room := Balance.PACKER_ROOM - stock(x)
	var sum := 0.0
	for m: String in Balance.MATS:
		var n := minf(s.carry[m], room - sum)
		if n > 0.0:
			x.stock[m] = x.stock.get(m, 0.0) + n
			s.carry[m] -= n
			sum += n
	if sum > 0.0:
		s.mark("first_pack")
	return sum


## Rampe: baut zuerst ein, was die Station gerade braucht, den Rest kauft der Hehler
func _deliver(x: Dictionary, m: String, n: float) -> void:
	var need: float = s.missing(true)[m]
	var put := minf(need, n)
	if put > 0.0:
		x.load["build_" + m] = x.load.get("build_" + m, 0.0) + put
	var rest := n - put
	if rest > 0.0:
		var v := rest * s.price(m)
		v += s.order_bonus(m, rest)
		x.load["loot_" + m] = x.load.get("loot_" + m, 0.0) + rest
		s.bonus(v)
		_minute.append([s.time, v])
	s.mark("first_ramp")


func _ramp(x: Dictionary, dt: float) -> void:
	x.wait += dt
	if x.wait < Balance.RAMP_FLIGHT or x.load.is_empty():
		return
	x.wait = 0.0
	_send(x)
	s.event.emit("ramp", {"cell": b.find_key(x)})


func _send(x: Dictionary) -> void:
	var loads: Array = []
	for kind: String in ["build", "loot"]:
		var l := {"kind": kind}
		var sum := 0.0
		for m: String in Balance.MATS:
			l[m] = x.load.get(kind + "_" + m, 0.0)
			sum += l[m]
		if sum > 0.0:
			loads.append(l)
	x.load = {}
	if not loads.is_empty():
		s.flights.append({"t": Balance.FLIGHT_TIME, "loads": loads})


func _machine(t: int, x: Dictionary, dt: float) -> void:
	var d: Dictionary = Balance.BUILD[x.id]
	for m: String in x.out:
		while x.out[m] > 0.01:
			var n := minf(Balance.CRATE, x.out[m])
			if not _push(t, x.dir, m, n):
				return                 # Ausgang verstopft: warten
			x.out[m] -= n
	x.busy = true
	for m: String in d.in:
		if x.stock.get(m, 0.0) < d.in[m] - 0.01:
			x.busy = false
			return
	x.work += dt * speed(x.id) / d.time
	if x.work >= 1.0:
		x.work = 0.0
		for m: String in d.in:
			x.stock[m] -= d.in[m]
		for m: String in d.out:
			x.out[m] = x.out.get(m, 0.0) + d.out[m]
			made[m] = made.get(m, 0.0) + d.out[m]
		s.event.emit("worked", {"cell": t})


func _robot(t: int, x: Dictionary, dt: float) -> void:
	var d: Dictionary = Balance.BUILD[x.id]
	for m: String in x.hold:           # volle Kisten zuerst aufs Band
		while x.hold[m] >= Balance.CRATE - 0.01 or (x.empty and x.hold[m] > 0.01):
			var n := minf(Balance.CRATE, x.hold[m])
			if not _push(t, x.dir, m, n):
				x.jam = x.get("jam", 0.0) + dt
				return
			x.jam = 0.0
			x.hold[m] -= n
	if x.empty:
		return
	x.wait += dt * speed(x.id)
	if x.wait < 1.0:
		return
	x.wait -= 1.0
	if x.target < 0 or not _diggable(x.target, d.depth) or randf() < 0.12:
		x.target = -1
		var low := 1e9
		for n in range_cells(t, d.range):
			if _diggable(n, d.depth) and s.grid.dug[n] + randf() * 0.15 < low:
				low = s.grid.dug[n]
				x.target = n
		if x.target < 0:
			x.empty = true
			s.event.emit("robot_empty", {"cell": t})
			return
	var got := s.empty_load()
	s.take(x.target, d.rate, d.depth, got)
	for m: String in got:
		if got[m] > 0.0:
			x.hold[m] = x.hold.get(m, 0.0) + got[m]
			s.by_machine += got[m]
	s.after_dig(x.target)
	s.event.emit("robot_dig", {"cell": t, "at": x.target, "mat": "s" if got.s > 0.0 else ("l" if got.l > got.e else "e")})


func _diggable(n: int, depth: float) -> bool:
	return s.grid.dug[n] < depth - 0.01 and s.can_dig(n)


## Neben dem Roboter ist wieder etwas zu holen (z. B. nach dem Abreißen eines Bandes)
func wake() -> void:
	for t: int in b:
		if not b[t].get("empty", false):
			continue
		var d: Dictionary = Balance.BUILD[b[t].id]
		for n in range_cells(t, d.range):
			if _diggable(n, d.depth):
				b[t].empty = false
				break


# ---------- Speichern ----------

func to_list() -> Array:
	var out: Array = []
	for t: int in b:
		out.append([t, b[t]])
	return out


func from_list(list: Array) -> void:
	b = {}
	_order.clear()
	for e: Array in list:
		if e.size() < 2 or not Balance.BUILD.has(e[1].get("id", "")):
			continue
		var x: Dictionary = fresh(e[1].id, int(e[1].dir), e[1].paid).merged(e[1], true)
		x.dir = int(x.dir)
		for k: String in ["target", "turn", "out_dir"]:
			if x.has(k):
				x[k] = int(x[k])
		for it: Dictionary in x.get("items", []):
			it.from = int(it.from)
		b[int(e[0])] = x
