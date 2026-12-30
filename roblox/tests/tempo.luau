-- Rechnet durch, wie schnell ein einzelner Spieler vorankommt: lune run tests/tempo [spieler]
local C = require("../src/shared/Config")
local G = require("../src/shared/Game")
local F = require("../src/shared/Factory")
local players = tonumber(require("@lune/process").args[1]) or 1
math.randomseed(4)
local g = G.new(11, require("@lune/process").args[2]); g:setTeam(players)
local W = C.DECK.w
local function T(x, z) return z * W + x + 1 end
local slots = { "band", "trenner", "brecher", "presse", "mischer", "ofen", "walzwerk", "schmiede", "band", "rampe" }
local rows, winds = 0, 0
local events, last, gap, gapAt = {}, 0, 0, 0
local function ev(s) if g.time - last > gap then gap, gapAt = g.time - last, g.time end; last = g.time; table.insert(events, string.format("%5.1f min  %-22s Geld/min Fabrik %d  Erde %.1f %%", g.time / 60, s, g.factory.income, g:share() * 100)) end
local bots = {}
for p = 1, players do bots[p] = { got = {}, n = 0, busy = 0 } end
local function car() for _, id in { "titan", "schaufelrad", "bagger", "minibagger" } do if g:has(id) then return id end end return nil end
local function shopping()
	-- billigstes Neues zuerst
	local best, cost, act = nil, 1e18, nil
	for _, t in C.TECH do
		local s = g:techState(t.id)
		if (s == "bereit" or s == "arm") and t.cost < cost then best, cost, act = t.id, t.cost, "tech" end
	end
	for _, s in C.SHOP do if not s.again and (g.own[s.id] or 0) < 1 and g:canBuy(s.id) and g:shopPrice(s.id) < cost then best, cost, act = s.id, g:shopPrice(s.id), "kauf" end end
	for _, u in C.UPS do if (not u.tech or g.tech[u.tech]) and (g.ups[u.id] or 0) < u.max and g:upPrice(u.id) * 1.2 < cost then best, cost, act = u.id, g:upPrice(u.id), "up" end end
	if best and g.money >= cost then
		if act == "tech" then g:unlock(best) elseif act == "kauf" then g:buy(best) else g:upgrade(best) end
		if act ~= "up" then ev(act .. " " .. best) end
		return true
	end
	-- Fabrik ausbauen, wenn das Geld reicht
	local f = g.factory
	if g.tech.roboter1 then
		for r = 0, rows - 1 do
			for i, id in slots do
				local t = T(i + 1, r * 2 + 1)
				if f.b[t].id ~= id and g.tech[C.build[id].tech] and g.money > f:price(id) * 1.1 then f:remove(t); f:place(t, id, 0); return true end
				if f.b[t].mk and f:mkPrice(t) and g.money > f:mkPrice(t) * 1.1 then f:improve(t); return true end
			end
			local rob = if g.tech.roboter3 then "roboter3" elseif g.tech.roboter2 and r % 3 == 1 then "roboter2" else nil
			local t = T(1, r * 2 + 1)
			if rob and f.b[t].id ~= rob and not (f.b[t].id == "roboter2" and r % 3 == 1) and g.money > f:price(rob) * 1.1 then f:remove(t); f:place(t, rob, 0); return true end
		end
		if f.demand > f.supply and g.tech.windrad and g.money > 300 and winds < 40 then f:place(T(14 + winds % 12, 12 + winds // 12), "windrad", 0); winds += 1; return true end
		if rows < 12 and g.money > f:price("roboter1") * (1.2 + rows * 0.3) then
			f:place(T(1, rows * 2 + 1), "roboter1", 0)
			for i, id in slots do f:place(T(i + 1, rows * 2 + 1), if id == "rampe" then id else "band", 0) end
			rows += 1; return true
		end
	end
	return false
end
local limit, t0 = 12 * 3600, os.clock()
while g.time < limit and g.earth == 1 and os.clock() - t0 < 55 do
	g:tick(0.25)
	for _, b in bots do
		b.busy -= 0.25
		while b.busy <= 0 do
			local c = car()
			if b.n >= g:room(c) then
				b.busy += if c then 16 else 12
				for m, n in b.got do g:deliver(m, n) end
				b.got, b.n = {}, 0
			else
				local ore = g:oreTool(c)
				local id = if ore and math.random() < 0.25 then g:findOre() else nil
				if id and g:open(g.nodes[id]) then
					b.n += g:mine(id, ore.ore * g:power(), b.got); b.busy += g:toolTime(ore) * 1.3
				else
					local cell = g:findCell(1) or g:findCell(4)
					local _, strong = g:toolFor(1, c)
					cell = g:findCell(strong) or g:findCell(4)
					if cell then
						local t, tier, force = g:digWith(g:layer(g.depth[cell]).tier, c)
						b.n += g:digAt(cell, t.units * g:power() * force, tier, t.wide, b.got); b.busy += g:toolTime(t) * 1.3
					else b.busy += 3 end
				end
			end
		end
	end
	if g.time % 1 < 0.2 then shopping() end
	if g.empty then g:mark("leer"); ev("ERDE LEER, Station Teil " .. g.part); break end
end
for _, e in events do print(e) end
print(string.format("Laengste Pause ohne Neues: %.1f min bei %.0f min, Verdient %d, Teil %d, Reihen %d, Windraeder %d", gap / 60, gapAt / 60, g.earned, g.part, rows, winds))
