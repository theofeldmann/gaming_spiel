extends SceneTree
## Spielt die Testversion ohne Bild durch und prüft die festen Regeln 1 bis 3.
## Start: godot --headless --path spiel -s tools/sim.gd

var s := GameState.new()
var log_lines: Array = []
var center := PlanetGrid.START
var idle_max := 0.0
var idle := 0.0
var cells: Array = []

# Annahmen über einen normalen Spieler
const TRIP := 9.0            # Meter vom Loch zur Zentrale
const SLOW := 1.45           # Menschen schauen sich um und treffen nicht jeden Stich


func _init() -> void:
	s.event.connect(func(k: String, d: Dictionary) -> void:
		if k == "milestone":
			log_lines.append([s.time, d.id]))
	var start := PlanetGrid.cell_at(center)
	var seen := {start: true}
	var q := [start]
	while cells.size() < 2600:
		var t: int = q.pop_front()
		cells.append(t)
		for n in s.grid.neighbours4(t):
			if not seen.has(n):
				seen[n] = true
				q.append(n)
	s.house_cells = PackedInt32Array(cells.slice(860, 868))
	wait(12.0)
	while not s.house_gone and s.time < 3600.0:
		step()
	var first := s.time
	while s.part < Balance.PARTS.size() and s.time < first + 5400.0:
		chapter2()
	report()
	quit()


func wait(t: float, useful := true) -> void:
	idle = 0.0 if useful else idle + t
	idle_max = maxf(idle_max, idle)
	while t > 0.0:
		var d := minf(t, 0.1)
		s.tick(d)
		t -= d


func fill(mat := "") -> void:
	var tool := s.tool()
	var i := 0
	while s.free_space() > 0.01 and i < cells.size():
		var t: int = cells[i]
		var deep: float = Balance.SOIL_DEPTH if mat == "e" else tool.depth
		if s.grid.dug[t] >= deep - 0.05 or s.dig(t).has("fail"):
			i += 1
			continue
		wait(s.tool().time * SLOW)


func step() -> void:
	# erst freischalten, dann kaufen, sobald es geht
	for id: String in ["spade", "barrow", "press", "cracker"]:
		if s.tech_state(id) == "ready":
			wait(5.0)
			s.unlock(id)
			return
		if s.tech_state(id) == "poor":
			break
	for it: Dictionary in s.shop_items():
		if it.id != "refill" and it.id != "boots" and s.money >= s.shop_price(it):
			wait(6.0)
			s.buy(it.id)
			wait(4.0)
			return
	if s.house_step() == "dig":
		for t in s.house_cells:
			while s.grid.dug[t] < Balance.HOUSE_DEPTH - 0.02:
				if s.free_space() < 0.01:
					haul()
				s.dig(t)
				wait(Balance.TOOLS.spade.time * SLOW)
		return
	if s.house_step() == "hook":
		for i in 4:
			wait(5.0)
			s.hook(i)
		return
	if s.house_step() == "lift":
		s.crank(0.1)
		wait(0.1)
		return
	var need := s.missing()
	# Ziegel machen, sobald die Presse da ist
	if s.has("press") and need.z > 0.0 and s.press_bricks < need.z and s.press_clay < Balance.CLAY_PER_BRICK:
		fill()
		wait(TRIP / Balance.WALK + 2.0)
		s.press_fill()
		while s.press_crank():
			wait(Balance.PRESS_HAND * SLOW)
		haul(false)
		return
	if s.press_bricks >= 1.0:
		if s.free_space() < 1.0:
			haul()
		s.press_take()
		wait(2.0)
		haul()
		return
	fill("e" if need.e > need.l and need.e > 0.0 else "")
	haul()


# ---------- Kapitel 2: Fabrik ----------

const PLAN := ["t:belt", "t:u_dig", "t:u_carry", "u:power", "u:room", "t:robot1", "m:robot1", "u:speed", "m:robot1", "t:autopress", "m:press", "t:hammer", "b:hammer", "u:power", "u:room",
	"t:wind", "w:", "t:u_trade", "u:price", "t:u_wide", "u:wide", "t:crusher", "m:press", "m:crush", "u:speed", "t:u_auto", "u:robot", "u:machine", "t:mixer", "t:robot2", "m:robot2", "w:", "m:mix", "u:price", "u:robot", "u:machine", "t:digger", "b:digger", "m:robot2", "u:power", "u:price", "u:wide"]
var plan_i := 0
var spot_i := 0
var press_t := -1
var idle_t := 0.0


## Eine Baueinheit an einen frischen Platz: Roboter, Band, Maschine, Band, Rampe
func module(kind: String) -> bool:
	var parts := {"robot1": ["robot1", "belt", "belt", "ramp"], "press": ["robot1", "belt", "autopress", "belt", "ramp"], "robot2": ["robot2", "belt", "belt", "belt", "ramp"],
		"crush": ["packer", "belt", "crusher", "belt", "ramp"], "mix": ["robot2", "belt", "crusher", "belt", "mixer", "belt", "ramp"]}
	var ids: Array = parts[kind]
	var cost := 0.0
	for id: String in ids:
		if not s.unlocked.has(Balance.BUILD[id].tech):
			return true
		cost += s.factory.price(id)
	if s.money < cost:
		return false
	var x := 0
	var y := 0
	while true:
		@warning_ignore("integer_division")
		y = 4 + (spot_i / 7) * 7
		x = 3 + (spot_i % 7) * 10
		spot_i += 1
		var free := true
		for i in ids.size():
			free = free and s.factory.can_place(PlanetGrid.idx(4, x + i, y), ids[i]) == ""
		if free:
			break
	for i in ids.size():
		var t := PlanetGrid.idx(4, x + i, y)
		wait(4.0)
		s.factory.place(t, ids[i], 0)
		if ids[i] == "packer":
			press_t = t
	return true


func chapter2() -> void:
	if plan_i < PLAN.size():
		var p: PackedStringArray = PLAN[plan_i].split(":")
		var ok := false
		match p[0]:
			"t": ok = s.unlocked.has(p[1]) or s.unlock(p[1]) or s.tech_state(p[1]) == "locked"
			"b": ok = s.has(p[1]) or s.buy(p[1])
			"u": ok = s.upgrade(p[1])
			"m": ok = module(p[1])
			"w":
				for y in range(70, 2, -1):
					if not ok and s.factory.can_place(PlanetGrid.idx(4, 76, y), "wind") in ["", "money"]:
						ok = s.factory.place(PlanetGrid.idx(4, 76, y), "wind", 0)
						break
		if ok:
			log_lines.append([s.time, "plan %s, %d Euro/min" % [PLAN[plan_i], s.factory.income]])
			plan_i += 1
			wait(6.0)
			return
	else:
		for u: Dictionary in Balance.UPGRADES:
			if s.upgrade(u.id):
				wait(8.0)
				return
	# leere Roboter umsetzen
	for t: int in s.factory.b.keys():
		var x: Dictionary = s.factory.b[t]
		if x.get("empty", false):
			wait(15.0)
			for n in s.factory.range_cells(t, Balance.BUILD[x.id].range):
				s.grid.set_dug(n, 0.0)          # steht für: an frischen Platz versetzt
			x.empty = false
	# Stein selbst in die Packstation vor dem Brecher kippen
	if press_t >= 0 and s.carry.s > 40.0 and s.factory.stock(s.factory.b[press_t]) < 100.0:
		wait(6.0)
		s.factory.fill(press_t)
		return
	fill()
	haul()


func haul(walk := true) -> void:
	if walk:
		wait(TRIP / Balance.WALK + 1.5)
	# Spieler wechseln ab: erst das Nötige einbauen, wenn der nächste Kauf noch weit weg ist
	var next: float = 1e9
	for it: Dictionary in s.shop_items():
		if it.id != "refill" and it.id != "boots":
			next = minf(next, s.shop_price(it))
	var may_build := s.has("bag") and (s.part < 1 or s.money + s.sell_value() < next * 0.55 or next > 1e8)
	for k in 4:
		if s.carried() < 0.01:
			break
		var r := s.build() if may_build and s.build_amount() > 0.0 else s.sell()
		if r == -2.0:
			s.launch()
			wait(2.0)
			s.build() if may_build and s.build_amount() > 0.0 else s.sell()
		wait(1.5)
	if s.capsule_fill() > Balance.CAPSULE - 5.0 or (s.capsule_fill() > 0.0 and may_build):
		s.launch()
		wait(2.0)
	wait(TRIP / Balance.WALK)


func report() -> void:
	var last := 0.0
	var gap := 0.0
	print("Zeitplan (Minuten:Sekunden)")
	for l: Array in log_lines:
		var novelty: bool = str(l[1]).begins_with("buy_") or str(l[1]).begins_with("part_") or str(l[1]).begins_with("tech_") or str(l[1]).begins_with("built_") or str(l[1]).begins_with("up_") or l[1] in ["first_dig", "first_order", "house_lift", "house_gone"]
		if novelty:
			gap = maxf(gap, l[0] - last)
			last = l[0]
		print("  %02d:%02d  %s" % [int(l[0]) / 60, int(l[0]) % 60, l[1]])
	print("Abgetragen: %d Einheiten = %.4f %%, verdient: %d Euro" % [s.grid.units, s.share() * 100.0, s.earned])
	var hand := s.by_hand / maxf(1.0, s.by_hand + s.by_machine)
	var ok := true
	for r: Array in [["Regel 1, längstes Warten", idle_max, Balance.RULE_MAX_WAIT, idle_max <= Balance.RULE_MAX_WAIT],
			["Regel 2, längste Zeit ohne Neues", gap, Balance.RULE_NEW_FIRST_HOUR, gap <= Balance.RULE_NEW_FIRST_HOUR],
			["Regel 3, Anteil Handarbeit", hand, Balance.RULE_HAND_SHARE, hand >= Balance.RULE_HAND_SHARE],
			["Ende erreicht", s.time, 1500.0, s.house_gone]]:
		print("%s: %.2f (Grenze %.2f) %s" % [r[0], r[1], r[2], "OK" if r[3] else "VERLETZT"])
		ok = ok and r[3]
	print("ERGEBNIS: ", "OK" if ok else "FEHLER")
