--!strict
-- Die Fabrik: Baender, Maschinen, Roboter. Reine Regeln, ohne Bild.
-- Jedes Gebaeude steht auf einem Bauplatz. Richtung: 0 = +X, 1 = +Z, 2 = -X, 3 = -Z.
local C = require("./Config")
local F = {}
F.__index = F

local DX, DZ = { [0] = 1, 0, -1, 0 }, { [0] = 0, 1, 0, -1 }
local W, H = C.DECK.w, C.DECK.h
F.DX, F.DZ = DX, DZ
local BELTS = { band = true, verteiler = true, zusammen = true, sortierer = true }

function F.new(game: any)
	return setmetatable({ g = game, b = {}, order = nil, minute = {}, income = 0, supply = C.POWER, demand = 0, uid = 0, version = 0, made = {} }, F)
end

function F.step(t: number, dir: number): number?
	local x, z = (t - 1) % W + DX[dir], (t - 1) // W + DZ[dir]
	if x < 0 or z < 0 or x >= W or z >= H then
		return nil
	end
	return z * W + x + 1
end

function F.xz(t: number): (number, number)
	return (t - 1) % W, (t - 1) // W
end
function F.dirTo(a: number, b: number): number -- Richtung zum Nachbarplatz
	for d = 0, 3 do
		if F.step(a, d) == b then
			return d
		end
	end
	return 0
end
function F.fresh(id: string, dir: number, paid: number): any
	local x: any = { id = id, dir = dir, paid = paid }
	local d = C.build[id]
	if BELTS[id] then
		x.items = {}
		if id == "sortierer" then
			x.mat = "sand"
		end
	elseif id == "einwurf" then
		x.stock, x.wait = {}, 0
	elseif d.make then
		x.stock, x.out, x.work, x.mk = {}, {}, 0, 1
	elseif d.rate then
		x.hold, x.phase, x.t = {}, "home", 0
	end
	return x
end

function F:price(id: string): number
	local d = C.build[id]
	local k = 1
	if d.rate then
		for _, x in self.b do
			if x.id == id then
				k *= C.ROBOT_GROW
			end
		end
	end
	return math.round(d.price * k * self.g:discount())
end

-- Eine Maschine darf direkt auf ein Band gesetzt werden, das Band wird dabei voll erstattet
function F:swaps(t: number, id: string): boolean
	local x = self.b[t]
	return x ~= nil and x.id == "band" and id ~= "band"
end

function F:check(t: number, id: string): string?
	local d = C.build[id]
	if not d or t ~= t or t < 1 or t > W * H or t % 1 ~= 0 then
		return "platz"
	elseif not self.g.tech[d.tech] then
		return "gesperrt"
	elseif self.b[t] and not self:swaps(t, id) then
		return "belegt"
	elseif d.rate and self:robots() >= C.MAX_ROBOTS then
		return "roboter"
	elseif self.g.money + 0.001 < self:price(id) then
		return "geld"
	end
	return nil
end

function F:place(t: number, id: string, dir: number): string?
	local why = self:check(t, id)
	if why then
		return why
	end
	local cost = self:price(id)
	if self.b[t] then
		self:remove(t)
	end
	self.g.money -= cost
	self.b[t] = F.fresh(id, dir, cost)
	self:changed()
	return nil
end

function F:changed()
	self.order = nil
	self.version += 1
end

function F:turn(t: number, dir: number)
	if self.b[t] then
		self.b[t].dir = dir
		self:changed()
	end
end

-- Preis der naechsten Maschinenstufe, oder nil wenn es keine gibt
function F:mkPrice(t: number): (number?, string?)
	local x = self.b[t]
	if not x or not x.mk then
		return nil, "keine"
	end
	local nxt = C.MK[x.mk + 1]
	if not nxt then
		return nil, "max"
	end
	if not self.g.tech["mk" .. (x.mk + 1)] then
		return nil, "gesperrt"
	end
	return math.round(C.build[x.id].price * nxt.cost * self.g:discount()), nil
end

function F:improve(t: number): string?
	local cost, why = self:mkPrice(t)
	if not cost then
		return why
	elseif self.g.money < cost then
		return "geld"
	end
	self.g.money -= cost
	local x = self.b[t]
	x.paid += cost
	x.mk += 1
	self:changed()
	return nil
end

-- Abreissen gibt das ganze Geld zurueck. Was noch drin liegt, wird verkauft.
function F:remove(t: number): number?
	local x = self.b[t]
	if not x then
		return nil
	end
	self.b[t] = nil
	self.g.money += x.paid
	local v = 0
	for _, it in x.items or {} do
		v += it.n * self.g:price(it.m)
	end
	for _, box in { x.stock or {}, x.out or {}, x.hold or {} } do
		for m, n in box do
			v += n * self.g:price(m)
		end
	end
	if v > 0 then
		self.g:earn(v)
	end
	self:changed()
	return x.paid
end

function F:robots(): number
	local n = 0
	for _, x in self.b do
		if x.phase then
			n += 1
		end
	end
	return n
end

function F:power(): number
	return if self.demand <= self.supply then 1 else self.supply / self.demand
end

function F:speed(x: any): number
	if BELTS[x.id] or x.id == "einwurf" then
		return C.BELT * (1 + self.g:effect("bandtempo"))
	end
	local k = self:power()
	if x.phase then
		return k * (1 + self.g:effect("roboter")) * (if self.g:hasPart("huelle") then 1 + C.BONUS.huelle else 1)
	end
	return k * (1 + self.g:effect("maschinen")) * C.MK[x.mk or 1].speed * (if self.g:hasPart("tuer") then 1 + C.BONUS.tuer else 1)
end

local function sum(box: any): number
	local v = 0
	for _, n in box do
		v += n
	end
	return v
end
F.sum = sum

-- Vom Ende her abarbeiten: erst rueckt vorn etwas weg, dann rueckt hinten nach
function F:sorted(): { number }
	local out, seen = {}, {}
	local keys = {}
	for t in self.b do
		table.insert(keys, t)
	end
	table.sort(keys)
	for _, t0 in keys do
		local path, t: any = {}, t0
		while t and self.b[t] and not seen[t] do
			seen[t] = true
			table.insert(path, t)
			t = F.step(t, self.b[t].dir)
		end
		for i = #path, 1, -1 do
			table.insert(out, path[i])
		end
	end
	return out
end

function F:tick(dt: number)
	local supply, demand = C.POWER, 0
	for _, x in self.b do
		local p = C.build[x.id].power or 0
		if p < 0 then
			supply -= p
		else
			demand += p
		end
	end
	self.supply, self.demand = supply, demand
	if not self.order then
		self.order = self:sorted()
	end
	for _, t in self.order do
		local x = self.b[t]
		if x.items then
			self:belt(t, x, dt)
		elseif x.work then
			self:machine(t, x, dt)
		elseif x.phase then
			self:robot(t, x, dt)
		elseif x.id == "einwurf" then
			self:intake(t, x, dt)
		end
	end
	local now = self.g.time
	while self.minute[1] and now - self.minute[1][1] > 60 do
		table.remove(self.minute, 1)
	end
	local inc = 0
	for _, e in self.minute do
		inc += e[2]
	end
	self.income = inc
end

-- Kiste an einen Bauplatz geben. dir = Fahrtrichtung beim Ankommen
function F:give(t: number?, dir: number, m: string, n: number, uid: number?): boolean
	local x = t and self.b[t]
	if not x then
		return false
	end
	if x.items then
		if (x.id == "band" or x.id == "zusammen") and (dir + 2) % 4 == x.dir then
			return false -- von vorn nimmt ein Band nichts an
		end
		local list = x.items
		local last = list[#list]
		if #list >= 2 or (last and (last.p < 0.5 or x.id == "verteiler" or x.id == "sortierer")) then
			return false
		end
		if x.id == "zusammen" and x.last == dir and x.asked and x.asked ~= dir and self.g.time - (x.askedAt or 0) < 0.3 then
			return false -- Zusammenfuehrer: alle Eingaenge kommen der Reihe nach dran
		end
		if x.id == "zusammen" then
			x.last, x.asked = dir, nil
		end
		if not uid then
			self.uid = self.uid % 60000 + 1
			uid = self.uid
		end
		table.insert(list, { m = m, n = n, p = 0, from = dir, u = uid })
		return true
	elseif x.id == "rampe" then
		self:deliver(m, n)
		x.got = (x.got or 0) + 1
		return true
	elseif x.work then
		if (dir + 2) % 4 == x.dir then
			return false
		end
		local fits = (x.stock[m] or 0) + n <= C.ROOM * (x.mk or 1) + 0.01
		if not self:needs(x, m) or (not fits and not x.busy) then
			-- Was die Maschine nicht braucht, laeuft durch. So verstopft nie etwas.
			if sum(x.out) + n > 3 * C.CRATE + 0.01 and (x.out[m] or 0) + n > C.CRATE + 0.01 then
				return false
			end
			x.out[m] = (x.out[m] or 0) + n
			return true
		end
		if not fits then
			return false
		end
		x.stock[m] = (x.stock[m] or 0) + n
		return true
	end
	return false
end

function F:needs(x: any, m: string): boolean
	for _, r in C.build[x.id].make do
		if r["in"][m] then
			return true
		end
	end
	return false
end

function F:push(t: number, dir: number, m: string, n: number, uid: number?): boolean
	local to = F.step(t, dir)
	local ok = self:give(to, dir, m, n, uid)
	if not ok and to and self.b[to] and self.b[to].id == "zusammen" and self.b[to].last ~= dir then
		self.b[to].asked, self.b[to].askedAt = dir, self.g.time
	end
	return ok
end

function F:belt(t: number, x: any, dt: number)
	local list = x.items
	local v = self:speed(x) * dt
	local limit = 1
	for _, it in list do
		it.p = math.min(limit, it.p + v)
		limit = it.p - 0.5
	end
	local it = list[1]
	if not it or it.p < 1 then
		return
	end
	if x.id == "band" or x.id == "zusammen" then
		if self:push(t, x.dir, it.m, it.n, it.u) then
			table.remove(list, 1)
		end
		return
	end
	-- Verteiler: reihum. Sortierer: gewaehltes Material geradeaus, alles andere zur Seite.
	local ways = { it.from, (it.from + 1) % 4, (it.from + 3) % 4 }
	if x.id == "sortierer" then
		ways = if it.m == x.mat then { it.from } else { (it.from + 1) % 4, (it.from + 3) % 4 }
	end
	local turn = x.turn or 0
	for k = 0, #ways - 1 do
		local at = (turn + k) % #ways
		if self:push(t, ways[at + 1], it.m, it.n, it.u) then
			x.turn = (at + 1) % #ways
			table.remove(list, 1)
			return
		end
	end
end

function F:intake(t: number, x: any, dt: number)
	x.wait -= dt
	if x.wait > 0 then
		return
	end
	for _, m in C.MATS do
		local have = x.stock[m.id] or 0
		if have > 0.01 then
			local n = math.min(C.CRATE, have)
			if self:push(t, x.dir, m.id, n) then
				x.stock[m.id] = have - n
				x.wait = 0.5 / self:speed(x)
				return
			end
		end
	end
end

-- Rampe: baut zuerst ein, was die Station gerade braucht, den Rest kaufen die Hehler
function F:deliver(m: string, n: number)
	local v = self.g:deliver(m, n)
	if v > 0 then
		local last = self.minute[#self.minute]
		if last and self.g.time - last[1] < 1 then
			last[2] += v
		else
			table.insert(self.minute, { self.g.time, v })
		end
	end
end

function F:machine(t: number, x: any, dt: number)
	local d = C.build[x.id]
	x.state = nil
	for _ = 1, 2 do -- eine schnelle Maschine schiebt auch schneller hinaus
		for _, m in C.MATS do
			local n = x.out[m.id]
			if n and n >= C.CRATE - 0.01 then
				if self:push(t, x.dir, m.id, C.CRATE) then
					x.out[m.id] = n - C.CRATE
				else
					x.state = "stau"
				end
				break
			elseif n and n > 0.01 and x.idle and x.idle > 8 and self:push(t, x.dir, m.id, n) then
				x.out[m.id] = 0 -- Reste nach einer Pause trotzdem hinausgeben
				break
			end
		end
	end
	local make
	for _, r in d.make do
		local ok = true
		for m, n in r["in"] do
			if (x.stock[m] or 0) < n - 0.01 then
				ok = false
				break
			end
		end
		if ok then
			make = r
			break
		end
	end
	x.busy = make ~= nil
	if not make then
		x.idle = (x.idle or 0) + dt
		return
	end
	x.idle = 0
	if x.state == "stau" and sum(x.out) > 6 * C.CRATE then
		return
	end
	x.work += dt * self:speed(x) / d.time
	while x.work >= 1 do
		x.work -= 1
		for m, n in make["in"] do
			x.stock[m] -= n
		end
		for m, n in make.out do
			x.out[m] = (x.out[m] or 0) + n
			self.made[m] = (self.made[m] or 0) + n
		end
		for m, n in make["in"] do
			if (x.stock[m] or 0) < n - 0.01 then
				x.work = math.min(x.work, 0.99)
				return
			end
		end
	end
end

-- Roboter: faehrt zur Grube, graebt, bis er voll ist, und bringt alles zu seiner Station
function F:robot(t: number, x: any, dt: number)
	local d = C.build[x.id]
	local g = self.g
	local k = self:speed(x)
	if x.phase == "home" then
		for m, n in x.hold do
			while x.hold[m] > 0.01 do
				local c = math.min(C.CRATE, x.hold[m])
				if (x.wait or 0) > 0 then
					x.wait -= dt
					return
				end
				if not self:push(t, x.dir, m, c) then
					x.state = "stau"
					return
				end
				x.hold[m] -= c
				x.wait = 0.36 / (1 + g:effect("bandtempo"))
			end
			x.hold[m] = nil
		end
		x.state = nil
		x.look = (x.look or 0) - dt
		if x.look > 0 then
			x.state = "leer"
			return
		end
		x.node, x.cell = nil, nil
		if d.ore then
			x.node = g:findOre()
			x.cell = x.node and g.nodes[x.node].cell
		else
			x.cell = g:findCell(d.tier)
		end
		x.slow = nil
		if not x.cell then -- nichts Passendes mehr da: langsam im harten Gestein weiter, statt herumzustehen
			x.cell = g:findCell(4)
			x.slow = d.tier < 4
		end
		if not x.cell then
			x.look = 5
			x.state = "leer"
			return
		end
		if x.node then
			g.nodes[x.node].taken = t
		end
		x.phase, x.t = "go", 0
	elseif x.phase == "go" then
		x.t += dt * k
		if x.t >= C.ROBOT_WAY then
			x.phase, x.t = "dig", 0
		end
	elseif x.phase == "dig" then
		x.t += dt
		if x.t < 0.5 then
			return
		end
		x.t -= 0.5
		local want = d.rate * k * 0.5
		local got = 0
		local node = x.node and g.nodes[x.node]
		if x.node then
			if node and node.kg > 0 and node.at <= g.depth[node.cell] + 1.5 then
				got = g:mine(x.node, want, x.hold)
			elseif node and node.kg > 0 then
				got = g:take(x.cell, want * 1.5, d.tier, x.hold)
			end
		else
			got = g:digAt(x.cell, if x.slow then want * C.SLOW.robot else want, if x.slow then 4 else d.tier, d.wide, x.hold)
			g.byRobot += got
		end
		if got <= 0.001 or sum(x.hold) >= d.load then
			x.phase, x.t = "back", 0
			if node then
				node.taken = nil
			end
		end
	elseif x.phase == "back" then
		x.t += dt * k
		if x.t >= C.ROBOT_WAY then
			x.phase, x.t = "home", 0
		end
	end
end

-- ---- Speichern ----
function F:save(): { any }
	local out = {}
	for t, x in self.b do
		local e: any = { t, x.id, x.dir, x.paid, x.mk or 0, x.mat or "" }
		local rest = {}
		for _, box in { x.stock or {}, x.out or {}, x.hold or {} } do
			for m, n in box do
				if n > 0.01 then
					rest[m] = math.round(((rest[m] or 0) + n) * 100) / 100
				end
			end
		end
		if next(rest) then
			e[7] = rest
		end
		if x.items and x.items[1] then -- Kisten, die gerade auf dem Band liegen
			e[7] = e[7] or {}
			e[8] = {}
			for _, it in x.items do
				table.insert(e[8], { it.m, it.n, math.round(it.p * 100) / 100, it.from })
			end
		end
		table.insert(out, e)
	end
	return out
end

function F:load(list: { any })
	self.b = {}
	for _, e in list do
		if C.build[e[2]] and e[1] >= 1 and e[1] <= W * H then
			local x = F.fresh(e[2], e[3], e[4])
			if x.mk then
				x.mk = math.clamp(e[5], 1, #C.MK)
			end
			if x.id == "sortierer" and C.mat[e[6]] then
				x.mat = e[6]
			end
			local box = x.hold or (x.id == "einwurf" and x.stock) or x.out
			if box and e[7] then
				for m, n in e[7] do
					if C.mat[m] then
						box[m] = n
					end
				end
			end
			if x.items and e[8] then
				for _, it in e[8] do
					if C.mat[it[1]] then
						self.uid = self.uid % 60000 + 1
						table.insert(x.items, { m = it[1], n = it[2], p = it[3], from = it[4], u = self.uid })
					end
				end
			end
			self.b[e[1]] = x
		end
	end
	self:changed()
end

return F
