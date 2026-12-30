--!strict
-- Der gemeinsame Spielstand: Erde, Geld, Skilltree, Station, Bestellungen. Reine Regeln, ohne Bild.
local C = require("./Config")
local Factory = require("./Factory")
local G = {}
G.__index = G

local MAX = 96 -- mehr Felder sind auch der groesste Planet nicht breit, danach sind sie nummeriert
G.MAX = MAX

function G.cell(i: number, k: number): number
	return (i - 1) * MAX + k + MAX // 2
end
function G.at(c: number): (number, number) -- i = Abstand vom Rand, k = seitlich
	return (c - 1) // MAX + 1, (c - 1) % MAX + 1 - MAX // 2
end
-- Mitte des Feldes in Studs
function G.pos(c: number): (number, number)
	local i, k = G.at(c)
	return -(i - 0.5) * C.CELL, (k - 0.5) * C.CELL
end
function G.cellAt(x: number, z: number): number?
	local i, k = math.floor(-x / C.CELL) + 1, math.floor(z / C.CELL) + 1
	if i < 1 or i > MAX or k <= -MAX // 2 or k > MAX // 2 then
		return nil
	end
	return G.cell(i, k)
end

-- ---------- Der Planet ----------
-- Eine Kugel mit Radius r. Ihre Mitte liegt so, dass die Oberflaeche bei x = 0, z = 0 genau auf Hoehe 0 an die Basis stoesst.
function G.middle(r: number): (number, number) -- x und y der Kugelmitte
	return -r / 2, -r * 0.8660254
end
function G.top(r: number, x: number, z: number): number -- Hoehe der unberuehrten Oberflaeche
	local cx, cy = G.middle(r)
	return cy + math.sqrt(math.max(0, r * r - (x - cx) ^ 2 - z * z))
end
function G.land(r: number, x: number, z: number, more: number?): boolean -- gehoert das zum Land, das man abgraben kann?
	return x < 0 and (x - G.middle(r)) ^ 2 + z * z <= (r * C.CAP + (more or 0)) ^ 2
end
function G.houseSpot(r: number): (number, number) -- x und Hoehe des Gartenhauses
	local x = -(C.HOUSE.i - 1 + C.HOUSE.size / 2) * C.CELL
	return x, G.top(r, x, 0)
end

-- Kilo in einem Feld bis zu dieser Tiefe
function G.mass(d: number): number
	local v, from = 0, 0
	for _, l in C.LAYERS do
		v += math.max(0, math.min(d, l.to) - from) * l.kg
		from = l.to
	end
	return v
end
local FULL = G.mass(C.DEPTH)

function G.new(seed: number?, diff: string?)
	local g: any = setmetatable({
		time = 0, money = 0, earned = 0, earth = 1, dense = 1, side = 0, seed = seed or 1,
		depth = {}, block = {}, nodes = {}, total = 0, left = 0,
		chests = {}, looted = {}, cells = {}, tech = {}, own = {}, ups = {}, booms = 0,
		part = 1, partDone = {}, order = nil, orderWait = C.ORDER.first,
		house = "da", hooks = 0, crank = 0, woods = {}, byHand = 0, byRobot = 0, marks = {},
		diff = if diff and C.diff[diff] then diff else "mittel", boost = 0, dirty = {}, news = {}, nodeVersion = 0, robotLook = 0, run = seed or 1,
	}, G)
	g.money = C.diff[g.diff].money
	g:density()
	g.factory = Factory.new(g)
	return g
end

function G:density()
	self.dense = C.diff[self.diff].dense * (1 + (self.earth - 1) * C.NEXT_DENSE)
end

-- Nachricht an alle: Schluessel aus Texts und Werte
function G:say(key: string, ...: any)
	table.insert(self.news, { key, ... })
end
function G:mark(id: string)
	if not self.marks[id] then
		self.marks[id] = self.time
	end
end

-- ---------- Erde ----------
local function rnd(seed: number) -- eigener Zufall, damit die Erde ueberall gleich entsteht
	local s = seed % 2147483647 + 1
	return function(): number
		s = s * 48271 % 2147483647
		return s / 2147483647
	end
end

function G:inside(c: number): boolean
	return self.depth[c] ~= nil
end

-- Erde fuer so viele Spieler. Sie waechst nur, sie schrumpft nie.
function G:setTeam(players: number): boolean
	local n = C.SIDE[math.clamp(players, 1, #C.SIDE)]
	if n <= self.side then
		return false
	end
	local first = self.side == 0
	for i = 1, MAX do
		for k = -MAX // 2 + 1, MAX // 2 do
			local c = G.cell(i, k)
			local x, z = G.pos(c)
			if self.depth[c] == nil and G.land(n, x, z) then
				self.depth[c] = 0
				self.total += FULL * self.dense
				self.left += FULL * self.dense
				table.insert(self.cells, c)
				self:oreFor(c)
			end
		end
	end
	self.side = n
	self.dirty = {} -- der ganze Planet wird danach neu gebaut
	if first then
		self:placeHouse()
	else
		self:say("groesser", n * 2)
	end
	return true
end
-- Hoehe des Bodens in diesem Feld
function G:ground(c: number): number
	local x, z = G.pos(c)
	return G.top(self.side, x, z) - (self.depth[c] or 0)
end

function G:oreFor(c: number)
	local r = rnd(self.seed * 7919 + self.earth * 104729 + c * 15731)
	r()
	r()
	local i, k = G.at(c)
	if (i * 7 + k * 3) % 11 == 0 and r() < 0.28 and not self:nearHouse(i, k) then
		self.woods[c] = math.floor(r() * 5) + 1 -- Baum, Busch oder Blume
	end
	if self:nearHouse(i, k) then
		return
	end
	local f = C.CHEST_FIRST
	if i == f.i and k == f.k and self.earth == 1 then
		self:chest(c, 1, f.at)
		return
	end
	if (i + k) % 2 == 0 then
		if (i + k) % 4 == 0 and r() < C.CHEST_SHARE * 4 then
			local pick, kind = r(), 1
			for n, e in C.CHESTS do
				kind = n
				pick -= e.part
				if pick <= 0 then
					break
				end
			end
			local e = C.CHESTS[kind]
			self:chest(c, kind, math.floor(e.from + r() * (e.to - e.from)))
		end
		return
	end
	if r() > C.ORE_SHARE * 2 then
		return
	end
	local pick, o = r(), C.ORES[1]
	for _, e in C.ORES do
		o = e
		pick -= e.part
		if pick <= 0 then
			break
		end
	end
	local at = math.floor(o.from + r() * (o.to - o.from))
	self.nodes[c] = { cell = c, mat = o.mat, at = at, kg = o.kg, full = o.kg }
	self.nodeVersion += 1
end

-- ---------- Schatztruhen ----------
function G:chest(c: number, kind: number, at: number)
	if not self.looted[c] then
		self.chests[c] = { cell = c, kind = kind, at = at }
		self.woods[c] = nil
	end
end
function G:chestOpen(e: any): boolean -- schaut sie schon heraus?
	return self.depth[e.cell] >= e.at - 0.3
end
-- Aufmachen: Geld fuer alle, Material fuer den, der sie findet
function G:loot(c: number, got: { [string]: number }): number?
	local e = self.chests[c]
	if not e or not self:chestOpen(e) then
		return nil
	end
	local d = C.CHESTS[e.kind]
	local v = self:pack(d.pts)
	self:earn(v)
	for m, n in d.mats do
		got[m] = (got[m] or 0) + n
	end
	self.chests[c], self.looted[c] = nil, true
	self.nodeVersion += 1
	self:mark("truhe")
	return v
end
function G:nearChest(x: number, z: number): number? -- die naechste, auch wenn sie noch vergraben ist
	local best, far = nil, 1e9
	for c in self.chests do
		local a, b = G.pos(c)
		local d = (a - x) ^ 2 + (b - z) ^ 2
		if d < far then
			best, far = c, d
		end
	end
	return best
end
-- Schatzregen: neue Truhen landen offen auf dem Boden
function G:rain(n: number): { number }
	local out = {}
	for _ = 1, n * 40 do
		local c = self.cells[math.random(#self.cells)]
		local i, k = G.at(c)
		if #out < n and i < 30 and math.abs(k) < 16 and not self:nearHouse(i, k) and not self.chests[c] and not self.nodes[c] and not self.block[c] and self.depth[c] < C.DEPTH - 1 then
			local d = self.depth[c]
			self.looted[c] = nil
			self:chest(c, C.RAIN, d) -- immer die gleiche Sorte: was man kauft, ist kein Zufall
			self.chests[c].rain = true
			table.insert(out, c)
		end
	end
	if #out < n then -- kein Platz mehr: dafuer Geld
		self:earn((n - #out) * self:pack(C.CHESTS[C.RAIN].pts))
	end
	self.nodeVersion += 1
	return out
end

function G:nearHouse(i: number, k: number): boolean
	local h = C.HOUSE
	return i >= h.i - 1 and i <= h.i + h.size and k >= -h.size // 2 and k <= h.size // 2 + 2
end

function G:houseCells(): ({ number }, { number })
	local inn, ring = {}, {}
	local h = C.HOUSE
	for i = h.i - 1, h.i + h.size do
		for k = -h.size // 2, h.size // 2 + 2 do
			local edge = i == h.i - 1 or i == h.i + h.size or k == -h.size // 2 or k == h.size // 2 + 2
			table.insert(if edge then ring else inn, G.cell(i, k))
		end
	end
	return inn, ring
end

function G:placeHouse()
	self.block = {}
	if self.house == "da" and self.earth == 1 then
		for _, c in (self:houseCells()) do
			self.block[c] = true
		end
	else
		self.house = "weg"
	end
end

function G:layer(d: number): any
	for _, l in C.LAYERS do
		if d < l.to - 0.001 then
			return l
		end
	end
	return nil
end

-- Wie tief darf man hier graben? Eine Erzader haelt das Feld auf, bis sie abgebaut ist.
function G:floor(c: number): number
	local n, e = self.nodes[c], self.chests[c]
	return if n and n.kg > 0 then n.at elseif e then e.at else C.DEPTH
end

function G:canDig(c: number, tier: number): boolean
	local d = self.depth[c]
	if not d or self.block[c] or d >= self:floor(c) - 0.001 then
		return false
	end
	return self:layer(d).tier <= tier
end

-- Nimmt bis zu amount Kilo aus einem Feld und legt sie in got
function G:take(c: number, amount: number, tier: number, got: { [string]: number }): number
	local sum = 0
	for _ = 1, #C.LAYERS do
		if amount <= 0.0001 or not self:canDig(c, tier) then
			break
		end
		local d = self.depth[c]
		local l = self:layer(d)
		local n = math.min(amount, (math.min(l.to, self:floor(c)) - d) * l.kg * self.dense)
		self.depth[c] = d + n / (l.kg * self.dense)
		got[l.mat] = (got[l.mat] or 0) + n
		amount -= n
		sum += n
	end
	if sum > 0 then
		self.left -= sum
		self.dirty[c] = true
		if self.woods[c] and self.depth[c] > 0.8 then
			self.woods[c] = nil
			self.nodeVersion += 1
			self:earn(C.TREE_MONEY)
			self:say("baum", C.TREE_MONEY)
		end
	end
	return sum
end

-- Ein Stich: die Mitte bekommt am meisten, der Rest geht an die Nachbarn
function G:digAt(c: number, amount: number, tier: number, wide: number, got: { [string]: number }): number
	local i0, k0 = G.at(c)
	local list, w = {}, 0
	for i = i0 - wide, i0 + wide do
		for k = k0 - wide, k0 + wide do
			local far = math.sqrt((i - i0) ^ 2 + (k - k0) ^ 2)
			if far <= wide + 0.5 and i >= 1 and i <= MAX and k > -MAX // 2 and k <= MAX // 2 and self.depth[G.cell(i, k)] then
				local n = G.cell(i, k)
				if self:canDig(n, tier) then
					-- hoehere Felder zuerst, so bleibt der Boden schoen glatt
					local up = math.clamp(1 + (self.depth[c] - self.depth[n]) * 0.35, 0.15, 4)
					local e = up * (1.2 - far / (wide + 1))
					table.insert(list, { n, e })
					w += e
				end
			end
		end
	end
	local sum = 0
	for _, e in list do
		sum += self:take(e[1], amount * e[2] / w, tier, got)
	end
	if sum > 0 then
		self:afterDig()
	end
	return sum
end

function G:share(): number
	return if self.total > 0 then math.clamp(self.left / self.total, 0, 1) else 1
end

function G:afterDig()
	if self.left <= self.total * C.REST and not self.empty then
		self.empty = true
		self:say("leer")
	end
end

-- ---------- Erz ----------
function G:mine(id: number, amount: number, got: { [string]: number }): number
	local n = self.nodes[id]
	if not n or n.kg <= 0 then
		return 0
	end
	local v = math.min(amount, n.kg)
	n.kg -= v
	got[n.mat] = (got[n.mat] or 0) + v
	self.nodeVersion += 1
	if n.kg <= 0.01 then
		self.nodes[id] = nil
		self:mark("erz")
	end
	return v
end

function G:open(n: any): boolean -- liegt die Ader frei?
	return self.depth[n.cell] >= n.at - 1.5
end

function G:findOre(): number?
	local best, low = nil, 1e9
	for id, n in self.nodes do
		if not (n.taken and self.factory.b[n.taken]) and not self.block[n.cell] then
			local v = n.at - self.depth[n.cell]
			if v < low then
				best, low = id, v
			end
		end
	end
	return best
end

function G:findCell(tier: number): number?
	local best, low = nil, 1e9
	for _ = 1, 40 do
		local c = self.cells[math.random(#self.cells)]
		if self:canDig(c, tier) and self.depth[c] < low then
			best, low = c, self.depth[c]
		end
	end
	if not best then
		for c, d in self.depth do
			if d < low and self:canDig(c, tier) then
				best, low = c, d
			end
		end
	end
	return best
end

-- ---------- Werkzeug ----------
function G:has(id: string): boolean
	return id == "loeffel" or (self.own[id] or 0) > 0
end

function G:effect(id: string): number
	return (self.ups[id] or 0) * C.up[id].step
end

function G:hasPart(id: string): boolean
	for i, p in C.PARTS do
		if p.id == id then
			return self.part > i
		end
	end
	return false
end

function G:toolTime(t: any): number
	return t.time * (1 - self:effect("tempo"))
end

-- Das beste Werkzeug fuer dieses Feld, oder die Stufe, die fehlt
-- mine = was nur dieser Spieler hat (Robux-Pass)
function G:toolFor(tier: number, car: string?, mine: any?, want: string?): (any, number)
	if car then
		local t = C.tool[car]
		return if t.tier >= tier then t else nil, t.tier
	end
	local best, top = nil, 0
	local strong = 0
	-- want = Werkzeug im gewaehlten Slot. Ist es zu schwach fuer diese Schicht, hilft das beste andere.
	for _, t in C.TOOLS do
		if not t.car and (self:has(t.id) or (mine and mine[t.id])) then
			strong = math.max(strong, t.tier)
			local v = if t.id == want then 1e9 else t.units / t.time
			if t.tier >= tier and v > top then
				best, top = t, v
			end
		end
	end
	return best, strong
end

-- Werkzeug fuer eine Schicht: Werkzeug, Stufe, Anteil der Kraft
function G:digWith(tier: number, car: string?, mine: any?, want: string?): (any, number, number)
	local t, strong = self:toolFor(tier, car, mine, want)
	if t then
		return t, if t.car then t.tier else strong, 1
	end
	if strong >= C.SLOW.from then
		return self:toolFor(strong, car, mine, want), tier, C.SLOW.hand
	end
	return nil, strong, 0
end

function G:oreTool(car: string?, mine: any?, want: string?): any
	if car then
		return C.tool[car]
	end
	local best, top = nil, 0
	for _, t in C.TOOLS do
		if not t.car and t.ore > 0 and (self:has(t.id) or (mine and mine[t.id])) and (if t.id == want then 1e9 else t.ore / t.time) > top then
			best, top = t, if t.id == want then 1e9 else t.ore / t.time
		end
	end
	return best
end

-- Die Slots eines Spielers: jedes Handwerkzeug und die Boeller
function G:slots(mine: any?): { string }
	local out = {}
	for _, t in C.TOOLS do
		if not t.car and (self:has(t.id) or (mine and mine[t.id])) then
			table.insert(out, t.id)
		end
	end
	if self.booms > 0 or self:has("boeller") then
		table.insert(out, "boeller")
	end
	return out
end
function G:power(): number
	return 1 + self:effect("kraft")
end
function G:room(car: string?): number
	local v = if car then C.CAR[car].room elseif self:has("karre") then C.CARRY.karre elseif self:has("sack") then C.CARRY.sack else C.CARRY.haende
	return math.floor(v * (1 + self:effect("platz")))
end

-- ---------- Geld ----------
function G:discount(): number
	return 1 - self:effect("rabatt")
end
function G:price(m: string): number
	local k = 1 + self:effect("preis") + (self.earth - 1) * C.NEXT_BONUS
	if self:hasPart("boden") then
		k += C.BONUS.boden
	end
	if self:hasPart("ring") then
		k += C.BONUS.ring
	end
	return C.price[m] * k * self:luck()
end
function G:luck(): number -- Schwierigkeit, doppeltes Geld auf Zeit, Pass eines Mitspielers
	return C.diff[self.diff].price * (if self.boost > 0 then 2 else 1) * (if self.double then 2 else 1)
end
-- Geschenk oder Kauf: Geldpunkte, Minuten doppeltes Geld, Boeller. Gibt das Geld zurueck.
function G:pack(pts: number): number
	return math.floor(pts * math.max(C.PACK.base, self.earned * C.PACK.part))
end
function G:gift(w: any): number
	local v = self:pack(w.pts or 0)
	self.money += v
	self.boost += (w.boost or 0) * 60
	self.booms += w.boom or 0
	if w.chest then
		self:rain(w.chest)
	end
	if w.mini then
		if (self.own.mini_flug or 0) < C.GIFT.minis then
			self.own.mini_flug = (self.own.mini_flug or 0) + 1
			self.tech.mini_fahr, self.tech.mini_flug = true, true
		else -- schon alle da: dafuer Geld
			v += self:pack(C.GIFT.mini)
			self.money += v
		end
	end
	if w.tool then
		local id = self:nextTool()
		if id then
			self.tech[id], self.own[id] = true, 1
			self:say("frei_da", id)
		else
			v += self:pack(C.GIFT.tool)
			self.money += v
		end
	end
	return v
end
function G:nextTool(): string? -- das naechste Handwerkzeug, das noch fehlt
	for _, id in { "spaten", "spitzhacke", "hammer", "bohrer" } do
		if not self:has(id) then
			return id
		end
	end
	return nil
end
function G:checkGoals()
	local gone = if self.earth > 1 or self.empty then 1 else 1 - self:share()
	for _, z in C.GOALS do
		if not self.marks[z.id] and ((z.at and gone >= z.at) or (z.mark and self.marks[z.mark])) then
			self:mark(z.id)
			self:say("ziel", z.id, self:gift(z))
		end
	end
end
function G:earn(v: number)
	self.money += v
	self.earned += v
end

function G:sell(m: string, n: number): number
	local v = n * self:price(m)
	local o = self.order
	if o and o.mat == m and o.left > 0 then
		local k = math.min(n, o.left)
		o.left -= k
		v += k * self:price(m) * (C.ORDER.factor - 1)
		if o.left <= 0.01 then
			self:say("bestellung_fertig")
			self:mark("bestellung")
			self.order, self.orderWait = nil, C.ORDER.pause
		end
	end
	self:earn(v)
	return v
end

function G:missing(): { [string]: number }
	local p = C.PARTS[self.part]
	local out = {}
	if p then
		for m, n in p.need do
			local v = n - (self.partDone[m] or 0)
			if v > 0.01 then
				out[m] = v
			end
		end
	end
	return out
end

function G:install(m: string, n: number): number
	local need = self:missing()[m]
	if not need then
		return 0
	end
	local v = math.min(n, need)
	self.partDone[m] = (self.partDone[m] or 0) + v
	if next(self:missing()) == nil then
		self:say("teil_fertig", C.PARTS[self.part].id)
		self:mark("teil_" .. C.PARTS[self.part].id)
		self.part += 1
		self.partDone = {}
	end
	return v
end

-- Von der Rampe: erst einbauen, dann verkaufen
function G:deliver(m: string, n: number): number
	n -= self:install(m, n)
	if n <= 0.001 then
		return 0
	end
	self:mark("fabrik_geld")
	return self:sell(m, n)
end

function G:nextOrder()
	local list = { "erde" }
	if self:has("spaten") then
		table.insert(list, "lehm")
	end
	if self:has("spitzhacke") then
		table.insert(list, "stein")
		table.insert(list, "kohle")
		table.insert(list, "kupfererz")
	end
	for m, n in self.factory.made do
		if n > 60 then
			table.insert(list, m)
		end
	end
	local m = list[math.random(#list)]
	-- so viel, dass man es in ein bis zwei Minuten schafft
	local n = math.clamp(self.earned ^ 0.55 * 1.6 / C.price[m] ^ 0.5, 15, 1500)
	n = math.max(10, math.round(n / 5) * 5)
	self.order = { mat = m, n = n, left = n }
	self:say("bestellung_neu", n, m)
end

-- ---------- Skilltree, Laden, Upgrades ----------
function G:techState(id: string): string
	local t = C.tech[id]
	if not t then
		return "zu"
	elseif self.tech[id] then
		return "frei"
	end
	for _, a in t.after do
		if not self.tech[a] then
			return "zu"
		end
	end
	return if self.money + 0.001 >= t.cost then "bereit" else "arm"
end

function G:unlock(id: string): boolean
	if self:techState(id) ~= "bereit" then
		return false
	end
	self.money -= C.tech[id].cost
	self.tech[id] = true
	self:mark("tech_" .. id)
	if C.tech[id].kind == "buy" then -- man hat es sofort in der Hand
		self.own[id] = math.max(1, self.own[id] or 0)
		if id == "boeller" then
			self.booms += C.BOOM.count
		end
	end
	self:say("tech_" .. C.tech[id].kind, id)
	return true
end

function G:shopPrice(id: string): number
	local s = C.shop[id]
	return math.round(s.price * self:discount() * (if s.max then (s.grow or 1.5) ^ (self.own[id] or 0) else 1))
end

function G:canBuy(id: string): boolean
	local s = C.shop[id]
	if not s or not (s.frei or self.tech[s.after or id]) then
		return false
	elseif s.again then
		return self:has(s.after)
	end
	return (self.own[id] or 0) < (s.max or 1)
end

function G:buy(id: string): boolean
	if not self:canBuy(id) or self.money + 0.001 < self:shopPrice(id) then
		return false
	end
	self.money -= self:shopPrice(id)
	if id == "nachschub" then
		self.booms += C.BOOM.count
	else
		self.own[id] = (self.own[id] or 0) + 1
	end
	self:mark("kauf_" .. id)
	self:say("gekauft", id)
	return true
end

function G:upPrice(id: string): number
	local u = C.up[id]
	return math.round(u.cost * u.grow ^ (self.ups[id] or 0) * self:discount())
end

function G:upgrade(id: string): boolean
	local u = C.up[id]
	if not u or (u.tech and not self.tech[u.tech]) or (self.ups[id] or 0) >= u.max or self.money + 0.001 < self:upPrice(id) then
		return false
	end
	self.money -= self:upPrice(id)
	self.ups[id] = (self.ups[id] or 0) + 1
	self:say("up_fertig", id, self.ups[id])
	return true
end

-- ---------- Gartenhaus ----------
function G:houseDug(): (number, number)
	local n, all = 0, 0
	for _, c in select(2, self:houseCells()) do
		all += 1
		if (self.depth[c] or 0) >= C.HOUSE.depth - 0.5 then
			n += 1
		end
	end
	return n, all
end
function G:houseStep(): string
	if self.house == "weg" then
		return "weg"
	elseif not self:hasPart("dach") then
		return "wartet"
	end
	local n, all = self:houseDug()
	return if n < all then "graben" elseif self.hooks < 4 then "haken" else "kurbeln"
end
function G:hook(): boolean
	if self:houseStep() ~= "haken" then
		return false
	end
	self.hooks += 1
	return true
end
function G:turnCrank(): boolean
	if self:houseStep() ~= "kurbeln" then
		return false
	end
	self.crank += 1
	if self.crank >= 5 then
		self.house = "weg"
		self.block = {}
		self:earn(C.HOUSE.money)
		self:mark("haus")
		self:say("haus_weg", C.HOUSE.money)
	end
	return true
end

-- ---------- Boeller ----------
function G:boom(c: number): (boolean, any)
	if not self.depth[c] then
		return false
	end
	local got = {}
	local i0, k0 = G.at(c)
	local mega = if self:has("superboeller") then C.BOOM.mega else 1
	local r = math.floor(C.BOOM.wide * mega)
	for i = i0 - r, i0 + r do
		for k = k0 - r, k0 + r do
			local far = math.sqrt((i - i0) ^ 2 + (k - k0) ^ 2)
			if far <= r + 0.3 and i >= 1 and i <= MAX and k > -MAX // 2 and k <= MAX // 2 and self.depth[G.cell(i, k)] then
				local n = G.cell(i, k)
				local l = self:layer(self.depth[n] or C.DEPTH)
				self:take(n, C.BOOM.deep * mega * (1 - far / (r + 1.5)) * (if l then l.kg * self.dense else 0), 3, got)
				if self.nodes[n] and self:open(self.nodes[n]) then
					self:mine(n, C.BOOM.ore, got)
				end
			end
		end
	end
	self:afterDig()
	return true, got -- was er loest, bleibt als Kapseln im Loch liegen
end

-- ---------- Ablauf ----------
function G:tick(dt: number)
	self.time += dt
	self.boost = math.max(0, self.boost - dt)
	self.factory:tick(dt)
	self:checkGoals()
	if self:hasPart("antenne") and not self.order then
		self.orderWait -= dt
		if self.orderWait <= 0 then
			self:nextOrder()
		end
	end
end

-- Die Erde ist leer: die naechste, groessere Runde. Alles, was man besitzt, bleibt.
function G:nextEarth(players: number)
	self.earth += 1
	self:density()
	self.depth, self.block, self.nodes, self.woods = {}, {}, {}, {}
	self.chests, self.looted, self.cells = {}, {}, {}
	self.side, self.total, self.left, self.empty = 0, 0, 0, false
	for _, x in self.factory.b do
		if x.phase then
			x.phase, x.t, x.node, x.cell, x.look = "home", 0, nil, nil, 0
		end
	end
	self:setTeam(players)
	self:mark("erde" .. self.earth)
	self:say("naechste", self.earth)
end

-- ---------- Speichern ----------
local A = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
function G:save(): any
	local d = table.create(MAX * MAX, "..")
	for c, v in self.depth do
		local n = math.floor(v / C.DEPTH * 4000 + 0.5)
		d[c] = string.sub(A, n // 64 + 1, n // 64 + 1) .. string.sub(A, n % 64 + 1, n % 64 + 1)
	end
	local nodes = {}
	for id, n in self.nodes do
		if n.kg < n.full then
			table.insert(nodes, { id, math.round(n.kg * 10) / 10 })
		end
	end
	local looted = {}
	for c in self.looted do
		table.insert(looted, c)
	end
	local rain = {} -- gekaufte und geschenkte Truhen, die noch offen herumstehen
	for c, e in self.chests do
		if e.rain then
			table.insert(rain, { c, e.kind, e.at })
		end
	end
	return {
		v = 3, looted = looted, rain = rain, left = self:share(), diff = self.diff, boost = math.floor(self.boost), paid = self.paid, finish = self.finish, run = self.run, owner = self.owner, seed = self.seed, time = math.floor(self.time), money = math.floor(self.money), earned = math.floor(self.earned), earth = self.earth,
		side = self.side, depth = table.concat(d), nodes = nodes, tech = self.tech, own = self.own, ups = self.ups, booms = self.booms, part = self.part, partDone = self.partDone,
		house = self.house, hooks = self.hooks, crank = self.crank, factory = self.factory:save(), marks = self.marks,
	}
end

function G.load(s: any): any
	local g = G.new(s.seed, s.diff)
	for _, k in { "boost", "paid", "finish", "run", "owner", "time", "money", "earned", "earth", "tech", "own", "ups", "booms", "part", "partDone", "house", "hooks", "crank", "marks" } do
		if s[k] ~= nil then
			g[k] = s[k]
		end
	end
	g:density()
	for _, box in { g.tech, g.own, g.ups } do -- alte Namen aus frueheren Fassungen aussortieren
		for id in box do
			if not (C.tech[id] or C.shop[id] or C.up[id]) then
				box[id] = nil
			end
		end
	end
	for _, t in C.TECH do -- frueher musste man nach dem Freischalten noch kaufen
		if t.kind == "buy" and g.tech[t.id] and not g.own[t.id] then
			g.own[t.id] = 1
		end
	end
	for _, c in s.looted or {} do
		g.looted[c] = true
	end
	for n, side in C.SIDE do
		if side == s.side then
			g:setTeam(n)
		end
	end
	local read = {}
	for i = 1, #A do
		read[string.sub(A, i, i)] = i - 1
	end
	for c in g.depth do
		local a, b = read[string.sub(s.depth, c * 2 - 1, c * 2 - 1)], read[string.sub(s.depth, c * 2, c * 2)]
		if a and b then
			local v = math.min(C.DEPTH, (a * 64 + b) / 4000 * C.DEPTH)
			g.depth[c] = v
			g.left -= G.mass(v) * g.dense
			if v > 0.8 then
				g.woods[c] = nil
			end
			if g.nodes[c] and v > g.nodes[c].at + 0.05 then
				g.nodes[c] = nil -- Boden ist schon tiefer: die Ader wurde abgebaut
			end
		end
	end
	for _, e in s.nodes or {} do
		if g.nodes[e[1]] then
			g.nodes[e[1]].kg = e[2]
		end
	end
	for _, e in s.rain or {} do
		g.looted[e[1]] = nil
		g:chest(e[1], e[2], e[3])
		g.chests[e[1]].rain = true
	end
	g.factory:load(s.factory or {})
	g.news = {}
	g:afterDig()
	return g
end

return G
