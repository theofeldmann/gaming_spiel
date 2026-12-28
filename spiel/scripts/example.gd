class_name Example
extends RefCounted
## Die Beispiel-Fabrik aus dem Hauptmenü: alles freigeschaltet, ein paar Bänder laufen schon.

const VIEW := Vector2(-2.0, -11.5)
const LOOK := Vector2(1.0, 6.0)
static var _s: GameState
static var _o := Vector2i.ZERO


static func fill(s: GameState) -> void:
	_s = s
	s.money = 20000.0
	for t: Dictionary in Balance.TECH:
		if t.kind != "later":
			s.unlocked[t.id] = true
	for id: String in ["bag", "spade", "barrow", "press", "cracker", "boots", "hammer", "digger", "rocket"]:
		s.owned[id] = true
	s.crackers = 5
	s.digger_dir = Geo.offset(PlanetGrid.START, -10.0, -4.0)
	s.part = 3
	s.installed = GameState.empty_load().merged({"e": 260.0, "l": 220.0, "z": 60.0}, true)
	s.shell = [["e", 260.0], ["l", 220.0], ["z", 60.0]]
	for m: String in ["first_dig", "first_sale", "first_ramp", "built_robot1", "first_launch"]:
		s.milestones[m] = 0.0
	var c := PlanetGrid.cell_at(Geo.offset(PlanetGrid.START, -6.0, -5.0))
	var g := PlanetGrid.to_grid(PlanetGrid.cell_dir(c))
	_o = Vector2i(int(g.x), int(g.y))
	for y in range(-4, 6):             # ein Stück ist schon ausgehoben
		for x in range(11, 18):
			var t := _cell(x, y)
			if s.can_dig(t) and not s.house_cells.has(t):
				s.grid.set_dug(t, 2.0 if y < 3 else 1.0)
	for y: int in [-3, -2, 2, 3]:      # rund um die kleinen Roboter ist die Erde schon weg
		for x in range(-1, 2):
			if x != 0 or absi(y) == 3:
				s.grid.set_dug(_cell(x, y), 1.0)
	# Hauptband nach rechts zur Rampe, zwei Roboter liefern Lehm und Erde
	var line := func(x0: int, x1: int, y: int) -> void:
		for x in range(x0, x1 + 1):
			_put(x, y, "belt", 0)
	_put(-2, 0, "packer", 0)
	line.call(-1, 1, 0)
	_put(0, 2, "robot1", 3)
	_put(0, 1, "belt", 3)
	_put(0, -2, "robot1", 1)
	_put(0, -1, "belt", 1)
	_put(2, 0, "sorter", 0)            # Lehm geradeaus in die Presse, Erde außen herum
	_put(3, 0, "belt", 0)
	_put(4, 0, "autopress", 0)
	_put(5, 0, "belt", 0)
	_put(2, 1, "belt", 1)
	_put(2, 2, "belt", 0)
	line.call(3, 5, 2)
	_put(6, 2, "belt", 3)
	_put(6, 1, "belt", 3)
	_put(2, -1, "belt", 3)
	_put(2, -2, "belt", 0)
	line.call(3, 5, -2)
	_put(6, -2, "belt", 1)
	_put(6, -1, "belt", 1)
	line.call(6, 7, 0)
	_put(8, 0, "ramp", 0)
	_put(4, 4, "wind", 0)
	_put(10, -1, "robot2", 2)          # Steinbruch mit Brecher
	_put(9, -1, "belt", 3)
	_put(9, -2, "belt", 3)
	_put(9, -3, "crusher", 2)
	_put(8, -3, "belt", 1)
	_put(8, -2, "belt", 1)
	_put(8, -1, "belt", 1)
	s.factory.b[_cell(-2, 0)].stock = {"e": 60.0, "l": 90.0}


static func _cell(x: int, y: int) -> int:
	return PlanetGrid.idx(4, clampi(_o.x + x, 0, Balance.N - 1), clampi(_o.y + y, 0, Balance.N - 1))


static func _put(x: int, y: int, id: String, dir: int) -> void:
	var t := _cell(x, y)
	if _s.can_dig(t):
		_s.factory.b[t] = Factory.fresh(id, dir, _s.factory.price(id))
