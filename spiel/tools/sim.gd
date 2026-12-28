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
	while cells.size() < 900:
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
	var tool: Dictionary = Balance.TOOLS[s.tool_id()]
	var i := 0
	while s.free_space() > 0.01 and i < cells.size():
		var t: int = cells[i]
		var deep: float = Balance.SOIL_DEPTH if mat == "e" else tool.depth
		if s.grid.dug[t] >= deep - 0.05 or s.dig(t).has("fail"):
			i += 1
			continue
		wait(tool.time * SLOW)


func step() -> void:
	# kaufen, sobald es geht
	for it: Dictionary in s.shop_items():
		if it.id != "refill" and it.id != "boots" and s.money >= it.price:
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


func haul(walk := true) -> void:
	if walk:
		wait(TRIP / Balance.WALK + 1.5)
	# Spieler wechseln ab: erst das Nötige einbauen, wenn der nächste Kauf noch weit weg ist
	var next: float = 1e9
	for it: Dictionary in s.shop_items():
		if it.id != "refill" and it.id != "boots":
			next = minf(next, it.price)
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
		var novelty: bool = str(l[1]).begins_with("buy_") or str(l[1]).begins_with("part_") or l[1] in ["first_dig", "first_order", "house_lift", "house_gone"]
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
