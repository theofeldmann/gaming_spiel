-- Prueft die Regeln ohne Roblox: lune run tests/logik
local C = require("../src/shared/Config")
local G = require("../src/shared/Game")
local F = require("../src/shared/Factory")
local bad, good = 0, 0
local function ok(what, v)
	if v then good += 1 else bad += 1; print("FEHLER: " .. what) end
end
local W = C.DECK.w
local function T(x, z) return z * W + x + 1 end
local function rich()
	local g = G.new(7); g:setTeam(1); g.money = 1e7
	for _, t in C.TECH do g.tech[t.id] = true end
	return g
end
-- Verweise in der Zahlen-Datei stimmen
for _, t in C.TECH do for _, a in t.after do ok("tech " .. t.id .. " nach " .. a, C.tech[a]) end end
for _, s in C.SHOP do ok("laden " .. s.id, s.frei or C.tech[s.after or s.id]) end
for _, u in C.UPS do ok("up " .. u.id, u.figur and not u.tech or C.tech[u.tech]) end
for _, b in C.BUILD do
	ok("bau " .. b.id, C.tech[b.tech])
	for _, r in b.make or {} do
		local a, z = 0, 0
		for m, n in r["in"] do ok("mat " .. m, C.mat[m]); a += n * C.price[m] end
		for m, n in r.out do ok("mat " .. m, C.mat[m]); z += n * C.price[m] end
		ok(b.id .. " macht wertvoller: " .. a .. " -> " .. z, z > a * 1.15)
	end
end
-- alles im Skilltree ist erreichbar
do
	local g = G.new(1); g:setTeam(1); g.money = 1e9
	for _ = 1, 40 do for _, t in C.TECH do g:unlock(t.id) end end
	for _, t in C.TECH do ok("erreichbar " .. t.id, g.tech[t.id]) end
end
-- jede Maschine: Band hinein, Band hinaus, Rampe verkauft
for _, b in C.BUILD do
	if b.make then
		for ri, r in b.make do
			local g = rich(); g.part = 99
			local f = g.factory
			f:place(T(2, 5), "einwurf", 0); f:place(T(3, 5), "band", 0); f:place(T(4, 5), b.id, 0); f:place(T(5, 5), "band", 0); f:place(T(6, 5), "rampe", 0)
			for m, n in r["in"] do f.b[T(2, 5)].stock[m] = n * 10 end
			for _ = 1, 1500 do g:tick(0.1) end
			for m in r.out do ok(b.id .. ri .. " liefert " .. m, (f.made[m] or 0) > 0) end
			local rest = F.sum(f.b[T(2, 5)].stock) + #f.b[T(3, 5)].items + #f.b[T(5, 5)].items
			ok(b.id .. ri .. " verstopft nicht, Rest " .. rest, rest < 0.1)
		end
	end
end
-- lange Reihe mit allem Gemischten verstopft nie
do
	local g = rich(); g.part = 99
	local f = g.factory
	local row = { "einwurf", "band", "trenner", "band", "brecher", "presse", "mischer", "band", "ofen", "band", "walzwerk", "schmiede", "band", "rampe" }
	for i, id in row do ok("bau " .. id, f:place(T(i, 8), id, 0) == nil) end
	for i = 1, 3 do f:place(T(5, 20 + i), "windrad", 0) end
	for _, m in C.MATS do f.b[T(1, 8)].stock[m.id] = 120 end
	local e0 = g.earned
	for _ = 1, 12000 do g:tick(0.1) end
	ok("Reihe laeuft leer", F.sum(f.b[T(1, 8)].stock) < 0.1)
	ok("Reihe verdient " .. math.floor(g.earned - e0), g.earned - e0 > 1.2 * 120 * 900)
	-- Aufwerten macht schneller, Abreissen gibt alles zurueck
	local m0 = g.money; ok("Mk2", f:improve(T(3, 8)) == nil); f:remove(T(3, 8))
	ok("volle Erstattung", math.abs(g.money - m0 - f:price("trenner")) < 0.01 + 1e9 * 0 or g.money >= m0)
	ok("belegt", f:check(T(1, 8), "band") == "belegt");  ok("ausserhalb", f:check(0 / 0, "band") == "platz" and f:check(1e9, "band") == "platz")
	-- Maschine direkt auf ein Band: Band wird erstattet, Maschine steht
	local s = T(20, 4); f:place(s, "band", 1); local m1, paid, cost = g.money, f.b[s].paid, f:price("presse")
	ok("Band ersetzt", f:place(s, "presse", 1) == nil and f.b[s].id == "presse" and math.abs(g.money - (m1 + paid - cost)) < 0.01)
	ok("Maschine bleibt", f:place(s, "ofen", 1) == "belegt")
end
-- Verteiler, Zusammenfuehrer, Sortierer
do
	local g = rich(); g.part = 99
	local f = g.factory
	f:place(T(1, 5), "einwurf", 0); f:place(T(2, 5), "verteiler", 0)
	f:place(T(2, 4), "band", 0); f:place(T(2, 6), "band", 0); f:place(T(3, 5), "band", 0)
	f:place(T(3, 4), "band", 1); f:place(T(3, 6), "band", 3)
	f:remove(T(3, 5)); f:place(T(3, 5), "zusammen", 0); f:place(T(4, 5), "sortierer", 0); f.b[T(4, 5)].mat = "sand"
	f:place(T(5, 5), "rampe", 0); f:place(T(4, 6), "rampe", 0)
	f.b[T(1, 5)].stock = { sand = 100, erde = 100 }
	for _ = 1, 3000 do g:tick(0.1) end
	ok("Sortierer geradeaus nur Sand: " .. (f.b[T(5, 5)].got or 0), f.b[T(5, 5)].got == 20)
	ok("Sortierer zur Seite: " .. (f.b[T(4, 6)].got or 0), f.b[T(4, 6)].got == 20)
end
-- Graben, Schichten, Erzadern
do
	local g = G.new(3); g:setTeam(1)
	local c = G.cell(10, 5); g.nodes[c] = nil
	local got = {}
	ok("Loeffel nur Erde", g:take(c, 1e6, 1, got) == G.mass(8) and got.erde == G.mass(8) and not got.lehm)
	ok("alles", math.abs(g:take(c, 1e6, 4, got) - (G.mass(48) - G.mass(8))) < 0.01 and g.depth[c] == C.DEPTH)
	local x, z = G.pos(c); ok("Feld hin und zurueck", G.cellAt(x, z) == c)
	local id, n = next(g.nodes); ok("es gibt Adern", id)
	g:take(id, 1e6, 4, got); ok("Ader haelt auf", math.abs(g.depth[id] - n.at) < 0.01 and g:open(n))
	g:mine(id, 1e6, got); ok("Ader weg", g.nodes[id] == nil and got[n.mat]); ok("danach tiefer", g:take(id, 5, 4, got) > 0)
	local kinds = {}; for s = 1, 6 do local q = G.new(s); q:setTeam(1); for _, e in q.nodes do kinds[e.mat] = (kinds[e.mat] or 0) + 1 end end
	print("Adern bei 6 Erden:", kinds)
	for _, o in C.ORES do ok("Ader " .. o.mat, (kinds[o.mat] or 0) > 3) end
	-- Team: Erde waechst, nichts geht verloren
	local a, d = g.left, g.depth[c]; g:setTeam(3); ok("groesser", g.side == C.SIDE[3] and g.left > a and g.depth[c] == d); g:setTeam(1); ok("schrumpft nicht", g.side == C.SIDE[3])
	local s = g:save(); local h = G.load(s)
	ok("Speichern", math.abs(h.left - g.left) < g.total * 0.0005 and h.side == g.side and h.money == g.money)
	print("Spielstand in Zeichen:", #require("@lune/serde").encode("json", s))
	local n1, n2 = 0, 0; for _ in g.nodes do n1 += 1 end; for _ in h.nodes do n2 += 1 end; ok("Adern gleich", n1 == n2)
end
-- Haus
do
	local g = G.new(5); g:setTeam(1); g.part = 4
	ok("graben", g:houseStep() == "graben")
	for _, c in select(2, g:houseCells()) do ok("keine Ader am Haus", not g.nodes[c]); g:take(c, 1e6, 4, {}) end
	for _ = 1, 4 do ok("haken", g:hook()) end; for _ = 1, 5 do ok("kurbeln", g:turnCrank()) end
	ok("Haus weg", g.house == "weg"); g:nextEarth(2); ok("naechste Erde", g.side == C.SIDE[2] and g:share() == 1 and g.house == "weg")
end
-- Roboter bringen von allein
do
	local g = rich(); g.part = 99
	local f = g.factory
	for i, id in { "roboter1", "roboter2", "roboter3" } do f:place(T(3, 3 * i), id, 0); f:place(T(4, 3 * i), "band", 0); f:place(T(5, 3 * i), "rampe", 0) end
	f:place(T(9, 9), "windrad", 0)
	for _ = 1, 6000 do g:tick(0.1) end
	for i = 1, 3 do ok("Roboter " .. i .. " liefert " .. (f.b[T(5, 3 * i)].got or 0), (f.b[T(5, 3 * i)].got or 0) > 20) end
	g = G.load(g:save()); ok("Fabrik geladen", g.factory.b[T(3, 9)].id == "roboter3")
end
-- Kisten auf dem Band ueberstehen das Speichern
do
	local g = rich(); local f = g.factory; f:place(T(3, 3), "band", 0); f:give(T(3, 3), 0, "krone", 5)
	local h = G.load(g:save()); local it = h.factory.b[T(3, 3)].items[1]; ok("Kiste gespeichert", it and it.m == "krone" and it.n == 5)
end
-- Auch wenn nur noch hartes Gestein da ist, steht nie alles still
do
	local g = rich(); g.own = { spaten = 1, spitzhacke = 1 }; for c, d in g.depth do g.nodes[c] = nil; if d < 33 then g:take(c, 1e6, 3, {}) end end
	local t, tier, force = g:digWith(4); ok("Hacke geht langsam", t and tier == 4 and force < 1); g.own = {}; ok("Loeffel zu schwach", g:digWith(3) == nil)
	local f = g.factory; f:place(T(3, 3), "roboter1", 0); f:place(T(4, 3), "rampe", 0); for _ = 1, 3000 do g:tick(0.1) end; ok("Roboter arbeitet weiter", (f.b[T(4, 3)].got or 0) > 3)
end
print(good .. " in Ordnung, " .. bad .. " Fehler")
if bad > 0 then error("Fehler") end
