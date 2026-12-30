--!nonstrict
-- Der Server: ein gemeinsames Spiel fuer alle. Er prueft jede Aktion und speichert.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local C = require(RS.Shared.Config)
local G = require(RS.Shared.Game)
local Models = require(RS.Shared.Models)
local Speicher = require(script.Speicher)
local Kasse = require(script.Kasse)
local Kapseln = require(script.Kapseln)
local Rang = require(script.Rang)

local net = Instance.new("RemoteEvent")
net.Name = "Netz"
net.Parent = RS
workspace:SetAttribute("Modelle", Models.prepare())
local Welt = require(script.Welt)
Welt.build()
local Lobby = require(script.Lobby)
local reserved = Lobby.reserved() -- eigener Server eines Teams, alles andere ist die Lobby
if not reserved then
	Lobby.build()
end

local g -- der gemeinsame Spielstand, in der Lobby leer
local P = {} -- Spieler -> { carry, car, ... }
local cars = {} -- { id, nr, model, arm, driver }
local carFolder = Instance.new("Folder")
carFolder.Name = "Fahrzeuge"
carFolder.Parent = workspace
local host, loading = nil, false
local seenF, seenN, had, some = -1, -1, 0, false -- zuletzt verschickter Stand von Fabrik, Adern, Kisten

local function tell(p, key, ...)
	net:FireClient(p, "sag", key, ...)
end
local function near(p, pos, dist)
	local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	return r ~= nil and (r.Position - pos).Magnitude <= dist
end
local function carried(d)
	local n = 0
	for _, v in d.carry do
		n += v
	end
	return n
end
local function roomOf(d) -- mit dem Pass "Endlos-Rucksack" wird nichts mehr voll
	return if d.pass.p_sack then 1e7 else g:room(d.car and d.car.id)
end
local function mine(d) -- Werkzeug, das nur diesem Spieler gehoert
	return if d.pass.p_stern then { sternenspaten = true } else nil
end
local function sendCarry(p)
	local d = P[p]
	if d and g then
		net:FireClient(p, "ladung", d.carry, roomOf(d), d.car and d.car.id)
	end
end
-- Gegrabenes kommt direkt in den Rucksack. Nur was nicht mehr hineinpasst, liegt als Kapsel auf dem Boden.
local function give(p, d, got, pos)
	local room, kept = roomOf(d) - carried(d), {}
	for m, n in got do
		local v = math.clamp(n, 0, math.max(0, room))
		if v > 0 then
			d.carry[m] = (d.carry[m] or 0) + v
			got[m] = n - v
			room -= v
			table.insert(kept, { C.matAt[m], math.round(v * 10) / 10 })
		end
	end
	local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	Kapseln.add(pos, got, r and r.Position)
	if #kept > 0 then
		net:FireClient(p, "beute", pos, kept)
	end
	sendCarry(p)
end
local function heapFull(d) -- liegt schon so viel herum, dass man erst abliefern sollte?
	return roomOf(d) - carried(d) <= 0.01 and Kapseln.mass >= g:room() * C.POD.heap
end
local function state()
	local dug, all = 0, 0
	local goals = {}
	for _, z in C.GOALS do
		goals[z.id] = g.marks[z.id] ~= nil
	end
	if g.house == "da" then
		dug, all = g:houseDug()
	end
	return {
		time = g.time, finish = g.finish, diff = g.diff, boost = g.boost, luck = g:luck(), marks = goals, paid = g.paid, plus = g.double, money = g.money, earned = g.earned, share = g:share(), side = g.side, earth = g.earth, empty = g.empty, tech = g.tech, own = g.own, ups = g.ups, booms = g.booms,
		part = g.part, partDone = g.partDone, order = g.order, house = g:houseStep(), hooks = g.hooks, crank = g.crank, dug = dug, dugAll = all,
		income = g.factory.income, supply = g.factory.supply, demand = g.factory.demand, team = #Players:GetPlayers(), host = host and host.UserId,
	}
end
local function sendState(p)
	if not g then
		return
	end
	if p then
		net:FireClient(p, "stand", state())
	else
		net:FireAllClients("stand", state())
	end
end

-- Wie tief jedes Feld schon ist: danach zeigt das Handy an, was man abbauen kann
local seenD = -1
local function deep(p, only)
	local out = {}
	for c in only or g.depth do
		local v = math.ceil((g.depth[c] or 0) * 50 - 0.01) -- lieber etwas zu tief: dann wechselt das Handy rechtzeitig das Feld
		if only or v > 0 then
			table.insert(out, c)
			table.insert(out, v)
		end
	end
	if p then
		net:FireClient(p, "tiefe", out, not only)
	else
		net:FireAllClients("tiefe", out, not only)
	end
end

-- ---------- Fabrik verschicken ----------
local function layout()
	local out = {}
	for t, x in g.factory.b do
		table.insert(out, { t, x.id, x.dir, x.mk or 0, x.mat or "" })
	end
	return out
end
local function nodes()
	local out, woods, chests = {}, {}, {}
	for c, e in g.chests do
		if g:chestOpen(e) then
			table.insert(chests, { c, e.kind })
		end
	end
	for id, n in g.nodes do
		if g:open(n) then
			table.insert(out, { id, n.mat, n.at, n.kg / n.full })
		end
	end
	for c, kind in g.woods do
		table.insert(woods, { c, kind })
	end
	return out, woods, chests
end
local function moving() -- Kisten und Roboter als kurzes Datenpaket
	local items, robots, info = {}, {}, {}
	for t, x in g.factory.b do
		if x.items then
			for _, it in x.items do
				table.insert(items, { it.u, t, C.matAt[it.m], math.floor(it.p * 200), it.from })
			end
		elseif x.phase then
			table.insert(robots, { t, x.phase, x.cell or 0, math.floor(x.t * 100) / 100, x.state or "", math.floor(g.factory.sum(x.hold)) })
		elseif x.work then
			table.insert(info, { t, if x.busy then 1 else 0, x.state or "" })
		elseif x.id == "einwurf" then
			table.insert(info, { t, math.floor(g.factory.sum(x.stock)), "" })
		elseif x.id == "rampe" then
			table.insert(info, { t, x.got or 0, "" })
		end
	end
	local b = buffer.create(#items * 7)
	for i, e in items do
		local o = (i - 1) * 7
		buffer.writeu16(b, o, e[1])
		buffer.writeu16(b, o + 2, e[2])
		buffer.writeu8(b, o + 4, e[3])
		buffer.writeu8(b, o + 5, e[4])
		buffer.writeu8(b, o + 6, e[5])
	end
	return b, robots, info
end

-- ---------- Spielfigur ----------
local function outfit(p)
	local d, ch = P[p], p.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not (d and hum and root) then
		return
	end
	if not g then -- in der Lobby ohne Ausruestung
		hum.UseJumpPower, hum.JumpPower, hum.WalkSpeed = true, C.JUMP, 24
		for _, n in { "Werkzeug", "Karre", "Rucksack", "Beutesack" } do
			if ch:FindFirstChild(n) then
				ch[n]:Destroy()
			end
		end
		return
	end
	hum.UseJumpPower = true
	hum.JumpPower = if d.car then 30 elseif g:has("stiefel") then C.JUMP_BOOTS else C.JUMP
	hum.WalkSpeed = (if d.car then C.CAR[d.car.id].speed else C.WALK) * (1 + g:effect("beine")) * (if d.car and d.pass.p_motor then 1.5 else 1)
	local function wear(name, model, to, off, want, size)
		local old = ch:FindFirstChild(name)
		if old and (not want or old:GetAttribute("Art") ~= model) then
			old:Destroy()
			old = nil
		end
		if want and not old and to then
			local m = Models.get(model, size)
			m.Name = name
			m:SetAttribute("Art", model)
			Models.weld(m, to, off)
			m.Parent = ch
		end
	end
	local hand = ch:FindFirstChild("RightHand") or ch:FindFirstChild("Right Arm")
	local grip = hand and hand:FindFirstChild("RightGripAttachment")
	local tool = d.tool or "loeffel"
	wear("Werkzeug", tool, hand, if tool == "boeller" then CFrame.new(0, -0.9, 0) elseif grip then grip.CFrame else CFrame.new(0, -1, 0) * CFrame.Angles(-math.pi / 2, 0, 0), not d.car)
	wear("Karre", "karre", root, CFrame.new(-3.3, -3, 0.6) * CFrame.Angles(0, math.pi, 0), g:has("karre") and not d.car, 0.6) -- neben der Figur, damit sie nicht die Sicht versperrt
	wear("Rucksack", "rucksack", ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso"), CFrame.new(0, 0.1, 0.95) * CFrame.Angles(0, math.pi, 0), g:has("rakete") and not d.car)
	-- der Beutesack: ein praller Stoffsack auf dem Ruecken, bis der Raketenrucksack kommt
	local back = ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")
	local bag, want = ch:FindFirstChild("Beutesack"), g:has("sack") and not g:has("rakete") and not d.car
	if bag and not want then
		bag:Destroy()
	elseif want and not bag and back then
		local m = Instance.new("Model")
		m.Name = "Beutesack"
		for _, e in { { Vector3.new(1.9, 2, 1.5), Vector3.new(0, -0.25, 1.1), "b98a56", Enum.PartType.Ball }, { Vector3.new(0.7, 0.5, 0.7), Vector3.new(0, 0.75, 0.95), "a67a48" }, { Vector3.new(0.9, 0.18, 0.9), Vector3.new(0, 0.55, 0.95), "7b3fd0" } } do
			local b = Instance.new("Part")
			b.Size, b.Color, b.Material = e[1], Color3.fromHex(e[3]), Enum.Material.Fabric
			b.Shape = e[4] or Enum.PartType.Block
			b.CanCollide, b.CanTouch, b.CanQuery, b.Massless = false, false, false, true
			b.CFrame = back.CFrame * CFrame.new(e[2])
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = back, b
			w.Parent = b
			b.Parent = m
		end
		m.Parent = ch
	end
end

-- ---------- Fahrzeuge ----------
local ARM = { minibagger = { "minibagger_arm", Vector3.new(1.27, 3.64, 1.45) }, bagger = { "bagger_arm", Vector3.new(2, 5.6, 2.4) }, schaufelrad = { "schaufelrad_dreh", Vector3.new(0, 9.1, 20.4) }, titan = { "titan_arm", Vector3.new(0, 25.5, 0) } }
local function parkCar(c, cf)
	c.arm.Parent = nil
	c.model:PivotTo(cf)
	c.arm.Parent = c.model
	c.arm:PivotTo(cf * CFrame.new(ARM[c.id][2]))
end
local function home(c)
	if c.id == "titan" then
		local t = C.SPOT.parken[4]
		return CFrame.new(t[1], 0.2, t[2])
	end
	local s = C.SPOT.parken[if c.id == "minibagger" then 1 elseif c.id == "bagger" then 2 else 3]
	return CFrame.new(s[1] + (c.nr - 1) * 3, 0.3, s[2] + (c.nr - 1) * 9 - (if c.nr > 1 then 4 else 0)) * CFrame.Angles(0, -math.pi / 2, 0)
end
local function syncCars()
	for i = #cars, 1, -1 do -- kaputte oder geloeschte Fahrzeuge neu bauen
		local c = cars[i]
		if not c.driver and (not c.model.Parent or not c.model:FindFirstChildWhichIsA("BasePart", true)) then
			c.model:Destroy()
			table.remove(cars, i)
		end
	end
	for id in C.CAR do
		for nr = 1, g.own[id] or 0 do
			local have = false
			for _, c in cars do
				have = have or (c.id == id and c.nr == nr)
			end
			if not have then
				local c = { id = id, nr = nr, model = Models.get(id), arm = Models.get(ARM[id][1]) }
				c.arm.Name = "Arm"
				c.arm.Parent = c.model
				c.model.Name = id .. nr
				c.model:SetAttribute("Auto", id)
				c.model:SetAttribute("Frei", true)
				parkCar(c, home(c))
				c.model.Parent = carFolder
				table.insert(cars, c)
			end
		end
	end
end
local function leaveCar(p, keep) -- keep = steigt nur um, die Ladung bleibt
	local d = P[p]
	local c = d and d.car
	if not c then
		return
	end
	d.car = nil
	c.driver = nil
	local ok = pcall(function()
		local seat = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		Models.unweld(c.arm, seat)
		Models.unweld(c.model, seat)
		c.model.Parent = carFolder
	end)
	if not ok then -- ging mit der Figur verloren
		return syncCars()
	end
	local ch = p.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if hum and root then
		local low = root.Position.Y - hum.HipHeight - root.Size.Y / 2
		local _, yaw = root.CFrame:ToOrientation()
		local cf = CFrame.new(root.Position.X, low, root.Position.Z) * CFrame.Angles(0, yaw + math.pi, 0)
		parkCar(c, cf)
		hum.HipHeight = d.hip or 2
		root.CFrame += Vector3.new(0, 2, 0)
	else
		parkCar(c, home(c))
	end
	c.model:SetAttribute("Frei", true)
	-- was nicht mehr in den Sack passt, wird gleich verkauft
	local over = carried(d) - roomOf(d)
	for m, n in d.carry do
		if over > 0 and not keep then
			local v = math.min(n, over)
			d.carry[m] = n - v
			g:sell(m, v)
			over -= v
		end
	end
	outfit(p)
	sendCarry(p)
end
local function enterCar(p, model)
	local d = P[p]
	local ch = p.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not (hum and root) or d.car or hum.Health <= 0 then
		return
	end
	for _, c in cars do
		if c.model == model and not c.driver and near(p, model:GetPivot().Position, 36) then
			c.driver, d.car = p, c
			d.hip = hum.HipHeight
			local s = C.CAR[c.id]
			root.CFrame = CFrame.new(model:GetPivot().Position + Vector3.new(0, s.seat + 6, 0)) * root.CFrame.Rotation
			hum.HipHeight = d.hip + s.seat
			local ground = -(hum.HipHeight + root.Size.Y / 2)
			local off = CFrame.new(-s.side, ground, 0) * CFrame.Angles(0, math.pi, 0)
			c.arm.Parent = nil
			Models.weld(c.model, root, off)
			Models.weld(c.arm, root, off * CFrame.new(ARM[c.id][2]))
			c.arm.Parent = c.model
			c.model.Parent = ch
			c.model:SetAttribute("Frei", false)
			outfit(p)
			sendCarry(p)
			return
		end
	end
end

-- ---------- Aktionen der Spieler ----------
local SPOT = C.SPOT
local function v3(s)
	return Vector3.new(s[1], 2, s[2])
end
local function tile(t)
	return Vector3.new(C.DECK.x + ((t - 1) % C.DECK.w + 0.5) * C.TILE, C.DECK_Y, ((t - 1) // C.DECK.w + 0.5 - C.DECK.h / 2) * C.TILE)
end
local function good(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 2000
end
local act = {}

function act.graben(p, d, pos)
	if not good(pos) then
		return
	end
	local car = d.car and d.car.id
	if not near(p, pos, (if car then C.CAR[car].reach + 12 else C.REACH + g:effect("arm") + 8 + (if d.slot == "laser" then C.tool.laser.far else 0))) then
		return
	end
	local now = os.clock()
	if now < (d.next or 0) then
		return
	end
	local c = G.cellAt(pos.X, pos.Z)
	if not c or not g.depth[c] then
		return
	end
	if g.block[c] then
		d.next = now + 1
		return tell(p, "hier_wohnt")
	end
	local chest = g.chests[c]
	if chest and g:chestOpen(chest) then
		return act.truhe(p, d, c)
	end
	local room = roomOf(d) - carried(d)
	if (car and room <= 0.01) or (not car and heapFull(d)) then
		d.next = now + 0.6
		return tell(p, if car then "voll" else "liegt")
	end
	if not car then
		room = 1e9
	end
	local into, own = {}, mine(d)
	local node = g.nodes[c]
	local tool, got, mat
	if node and g:open(node) then
		tool = g:oreTool(car, own, d.slot)
		if not tool then
			d.next = now + 1
			return tell(p, "braucht_hacke")
		end
		mat = node.mat
		got = g:mine(c, math.min(room, tool.ore * g:power()), into)
	else
		local l = g:layer(g.depth[c])
		if not l then
			return
		end
		local tier, force
		tool, tier, force = g:digWith(l.tier, car, own, d.slot)
		if not tool then
			d.next = now + 1
			return tell(p, "braucht" .. l.tier)
		end
		mat = l.mat
		if force < 1 and now > (d.slow or 0) then
			d.slow = now + 45
			tell(p, "langsam")
		end
		local wide = tool.wide + (if tool.id == "loeffel" then 0 else math.floor(g:effect("breite")))
		got = g:digAt(c, math.min(room, tool.units * g:power() * force * (1 + g:effect("breite") * 0.3)), tier, wide, into)
	end
	d.next = now + g:toolTime(tool) * 0.85 / (if d.pass.p_tempo then 2 else 1)
	if got > 0 then
		g.byHand += got
		d.dug = now
		give(p, d, into, pos)
		if not car and d.tool ~= tool.id then
			d.tool = tool.id
			outfit(p)
		end
		p:SetAttribute("Geraet", tool.id)
		p:SetAttribute("Schlag", (p:GetAttribute("Schlag") or 0) % 1000 + 1)
		for q in P do
			if q ~= p then
				net:FireClient(q, "staub", pos, mat)
			end
		end
	end
end
function act.truhe(p, d, c)
	if type(c) ~= "number" or not g.chests[c] then
		return
	end
	local x, z = G.pos(c)
	local pos = Vector3.new(x, g:ground(c) + 1, z)
	if not near(p, pos, if d.car then C.CAR[d.car.id].reach + 20 else 34 + g:effect("arm")) then
		return
	end
	local got, kind = {}, g.chests[c].kind
	local v = g:loot(c, got)
	if v then
		local text = {}
		for m, n in got do
			table.insert(text, { C.matAt[m], n })
		end
		give(p, d, got, pos)
		net:FireAllClients("truhe_auf", pos, kind, v, text, p.Name)
	end
end
-- Ein Foerderband am Stueck: Liste aus Bauplatz und Richtung
function act.strecke(p, _, list)
	if type(list) ~= "table" or #list > 728 then
		return
	end
	local f, n, cost = g.factory, 0, 0
	for _, e in list do
		local t, dir = type(e) == "table" and e[1], type(e) == "table" and e[2]
		if type(t) ~= "number" or not (dir == 0 or dir == 1 or dir == 2 or dir == 3) then
			return
		end
		local x = f.b[t]
		if x and x.id == "band" then
			f:turn(t, dir)
		elseif not x then
			local price = f:price("band")
			local why = f:place(t, "band", dir)
			if why == "geld" then
				tell(p, "bau_geld")
				break
			elseif not why then
				n += 1
				cost += price
			end
		end
	end
	if n > 0 then
		g:mark("bau_band")
		tell(p, "strecke_da", n * C.METER, cost)
	end
end

function act.verkaufen(p, d)
	if not near(p, v3(SPOT.verkauf), 22) then
		return
	end
	local v = 0
	for m, n in d.carry do
		v += g:sell(m, n)
	end
	if v > 0 then
		d.carry = {}
		tell(p, "verkauft", math.floor(v))
		sendCarry(p)
		net:FireClient(p, "kasse", math.floor(v))
	else
		tell(p, "leer_tasche")
	end
end

function act.einbauen(p, d)
	if not near(p, v3(SPOT.station), 22) then
		return
	end
	local sum = 0
	for m, n in d.carry do
		local v = g:install(m, n)
		d.carry[m] = n - v
		sum += v
	end
	if sum > 0 then
		tell(p, "eingebaut", math.floor(sum + 0.5))
		sendCarry(p)
	else
		tell(p, "nichts_passt")
	end
end

function act.einwurf(p, d, t)
	local x = g.factory.b[t]
	if not x or x.id ~= "einwurf" or not near(p, tile(t), 26) then
		return
	end
	local room, sum = C.INTAKE - g.factory.sum(x.stock), 0
	for m, n in d.carry do
		local v = math.min(n, room - sum)
		if v > 0 then
			x.stock[m] = (x.stock[m] or 0) + v
			d.carry[m] = n - v
			sum += v
		end
	end
	if sum > 0 then
		tell(p, "eingefuellt", math.floor(sum + 0.5))
		sendCarry(p)
	else
		tell(p, if room <= 0 then "einwurf_voll" else "leer_tasche")
	end
end

function act.sortieren(p, _, t, m)
	local x = g.factory.b[t]
	if x and x.id == "sortierer" and C.mat[m] then
		x.mat = m
		g.factory:changed()
	end
end

local function side(dir)
	return dir == 0 or dir == 1 or dir == 2 or dir == 3
end
function act.bauen(p, _, t, id, dir)
	if type(t) ~= "number" or type(id) ~= "string" or not side(dir) then
		return
	end
	local why = g.factory:check(t, id) or g.factory:place(t, id, dir)
	if why then
		tell(p, "bau_" .. why)
	else
		g:mark("bau_" .. id)
	end
end
function act.drehen(_, _, t, dir)
	if type(t) == "number" and side(dir) then
		g.factory:turn(t, dir)
	end
end
function act.abreissen(p, _, t)
	local v = g.factory:remove(t)
	if v then
		tell(p, "abgerissen", v)
	end
end
function act.aufwerten(p, _, t)
	local why = g.factory:improve(t)
	if why then
		tell(p, "mk_" .. why)
	else
		tell(p, "mk_fertig", g.factory.b[t].mk)
	end
end
local function hold(p, id) -- Geraet in die Hand, auch auf der Slot-Leiste
	local d = P[p]
	local list = g:slots(mine(d))
	if not id then -- das Beste, was man hat
		for _, s in list do
			if s ~= "boeller" then
				id = s
			end
		end
	end
	if table.find(list, id) then
		d.tool, d.slot = id, id
		net:FireClient(p, "slot", id)
		outfit(p)
	end
end
local function equip(id, who) -- Neues hat jeder sofort in der Hand
	sendState() -- erst der neue Stand, sonst kennt die Slot-Leiste das Geraet noch nicht
	local old = who and P[who].car
	if C.CAR[id] and who and (not old or C.CAR[old.id].room < C.CAR[id].room) then -- wer das Fahrzeug holt, sitzt gleich darin, auch wenn er schon in einem kleineren faehrt
		if old then
			leaveCar(who, true)
		end
		for _, c in cars do
			if c.id == id and not c.driver and who.Character then
				parkCar(c, home(c))
				who.Character:PivotTo(c.model:GetPivot() + Vector3.new(0, 6, 0))
				task.defer(function()
					if P[who] and g then
						enterCar(who, c.model)
					end
				end)
				break
			end
		end
	end
	for q, e in P do
		if id == "boeller" or C.tool[id] and not C.tool[id].car then
			e.tool, e.slot = id, id
			net:FireClient(q, "slot", id)
		end
		outfit(q)
		sendCarry(q)
		if C.tool[id] or C.shop[id] or id == "rakete" or id == "karre" or id == "sack" or id == "stiefel" then
			net:FireClient(q, "neu_da", id)
		end
	end
end
function act.skill(p, _, id)
	if g:unlock(id) and C.tech[id].kind == "buy" then
		syncCars()
		equip(id, p)
	end
end
function act.kaufen(p, _, id)
	if g:buy(id) then
		syncCars()
		if id ~= "nachschub" then
			equip(id, p)
		end
		for q in P do
			outfit(q)
			sendCarry(q)
		end
	end
end
function act.upgrade(_, _, id)
	if g:upgrade(id) then
		for q in P do
			outfit(q)
			sendCarry(q)
		end
	end
end
local function houseAt()
	local x, y = G.houseSpot(g.side)
	return Vector3.new(x, y, 0)
end
function act.tutor() -- Tutorial geschafft: kleine Belohnung, einmal je Welt
	g:mark("tutor")
end
function act.haken(p)
	if near(p, houseAt(), 60) then
		g:hook()
	end
end
function act.kurbeln(p)
	if near(p, houseAt(), 60) then
		g:turnCrank()
	end
end
function act.testgeld() -- Taste T, geht nur in Roblox Studio und nie im echten Spiel
	if game:GetService("RunService"):IsStudio() then
		g.money += 50000
		g.test = true -- zaehlt nicht fuer die Rangliste
	end
end
function act.heim(p, d)
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		p.Character:PivotTo(CFrame.new(SPOT.start[1], if d.car then C.CAR[d.car.id].seat + 8 else 5, SPOT.start[2]) * CFrame.Angles(0, math.pi / 2, 0))
	end
end
local function allHome() -- bevor neue Erde kommt: alle heraus aus der Grube
	for q, d in P do
		leaveCar(q)
		act.heim(q, d)
	end
	for _, c in cars do
		parkCar(c, home(c))
	end
end
function act.holen(p) -- leere Fahrzeuge zurueck auf den Parkplatz
	if near(p, v3(SPOT.holen), 24) then
		syncCars()
		for _, c in cars do
			if not c.driver then
				parkCar(c, home(c))
			end
		end
	end
end
function act.einsteigen(p, _, model)
	if typeof(model) == "Instance" then
		enterCar(p, model)
	end
end
function act.aussteigen(p)
	leaveCar(p)
end
function act.boeller(p, d, pos)
	if not good(pos) or not near(p, pos, 90) or os.clock() < (d.boom or 0) then
		return
	end
	local c = G.cellAt(pos.X, pos.Z)
	if not c or not g.depth[c] then
		return
	end
	if d.slot ~= "boeller" or d.car then
		return
	end
	if g.booms < 1 then
		return tell(p, "keine_boeller")
	end
	g.booms -= 1 -- gezaehlt wird beim Werfen
	d.boom = os.clock() + 1
	local world = g
	net:FireAllClients("wurf", p, pos)
	task.delay(C.BOOM.fuse, function()
		if g ~= world then -- inzwischen eine andere Welt
			return
		end
		local done, got = g:boom(c)
		if done then
			net:FireAllClients("knall", pos, g:has("superboeller"))
			Kapseln.add(pos, got, nil, C.BOOM.rest) -- bleibt erst einmal im Loch liegen, danach laeuft man hin und sammelt ein
		end
	end)
end
function act.slot(p, d, id)
	if type(id) == "string" and table.find(g:slots(mine(d)), id) then
		d.slot = id
		d.tool = id
		outfit(p)
	end
end
function act.naechste(p)
	if g.empty then
		Kapseln.clear(g)
		allHome()
		g:nextEarth(#Players:GetPlayers())
		Welt.pit(g)
		net:FireAllClients("neue_erde", g.earth)
		seenF, seenN = -1, -1
	end
end
function act.geschichte(_, d)
	d.seen = true
end
-- eine andere Welt aufbauen: neu oder aus dem Speicher
local function swap(new)
	Kapseln.clear(nil)
	allHome()
	for _, c in cars do
		c.model:Destroy()
	end
	cars = {}
	g = new
	g:setTeam(#Players:GetPlayers())
	Welt.pit(g)
	g.news = {}
	syncCars()
	net:FireAllClients("neue_erde", g.earth)
	seenF, seenN = -1, -1
	for q, d in P do
		d.carry, d.tool, d.slot = {}, nil, nil
		sendCarry(q)
	end
	Kasse.changed() -- die Paesse gelten auch in der neuen Welt
	sendState()
	for q in P do
		hold(q)
	end
end
function act.neu(p, d)
	-- ganz von vorn: nur der Gastgeber darf das. Ersetzt wird nur die Welt, die gerade laeuft.
	if p ~= host then
		return tell(p, "nur_gastgeber")
	end
	local before = d.force or g.run
	local new = G.new(math.random(1, 1e6), g.diff)
	new.run, new.owner = os.time(), g.owner
	swap(new)
	if not d.noSave and not Speicher.save(p, g:save(), before, d) then
		d.force = before -- der naechste Speichertakt holt es nach
		tell(p, "nicht_gespeichert")
	end
end
function act.welt(p, d)
	if p ~= host or #Players:GetPlayers() > 1 then
		return tell(p, "welt_allein")
	end
	if d.noSave or d.swap then
		return tell(p, "welt_aus")
	end
	d.swap = true
	Kapseln.clear(g)
	for m, n in d.carry do -- die Ladung gehoert zu dieser Welt
		g:sell(m, n)
	end
	d.carry = {}
	sendCarry(p)
	local saved = Speicher.save(p, g:save(), d.force, d)
	d.force = if saved then nil else d.force
	local save = saved and Speicher.load(p)
	d.swap = nil
	if not save or P[p] ~= d or #Players:GetPlayers() > 1 then
		return tell(p, if save then "welt_allein" else "nicht_gespeichert")
	end
	local other = Speicher.pick(save, true)
	local fine, new = pcall(function()
		return other and G.load(other)
	end)
	if fine and new then
		swap(new)
		tell(p, "welt_da")
	else
		tell(p, "welt_keine")
	end
end

-- ---------- Lobby, Belohnungen, Robux ----------
local function lobbyInfo(p)
	local d = P[p]
	local own = Speicher.pick(d.save)
	return {
		seen = d.seen or false, saves = d.why,
		world = own and { share = own.left or 0, diff = own.diff or "mittel", side = own.side, earth = own.earth, time = own.time } or nil,
	}
end
local function sendBonus(p)
	local d = P[p]
	net:FireClient(p, "bonus", { tag = Kasse.dailyState(d), pass = d.pass, studio = Run:IsStudio() })
end
local function passes() -- ein Pass "Doppeltes Geld" hilft dem ganzen Team
	local any, help = false, false
	for _, d in P do
		for id in d.pass do
			for _, more in C.robux[id].gives or {} do -- das Startpaket enthaelt andere Paesse
				d.pass[more] = true
			end
			help = help or id ~= "p_vip"
		end
		any = any or d.pass.p_doppelt == true
	end
	for p, d in P do
		if g and d.pass.p_stern and not d.star then
			d.star = true
			hold(p, "sternenspaten")
		end
	end
	if g then
		g.double = any
		g.paid = g.paid or help
	end
	for p in P do
		sendBonus(p)
		if g then
			outfit(p)
			sendCarry(p)
		end
	end
end
local store
local function redeem(p)
	local d = P[p]
	if d and d.noSave and d.why ~= "studio" then
		return -- wird nicht gespeichert, also bleibt das Postfach fuers naechste Mal zu
	end
	local before = g and g:nextTool()
	if g and d and Kasse.redeem(p, g, function(...)
		tell(p, ...)
	end) then
		syncCars()
		if before and g:has(before) then
			equip(before)
		end
		for q in P do
			outfit(q)
		end
		store(p) -- sofort sichern, damit nichts verloren geht
	end
end
Kasse.changed = passes
Kasse.post = function(p)
	if g then
		redeem(p)
	else
		tell(p, "post_wartet")
	end
end
Kasse.setup(P)
Lobby.failed(function(p)
	tell(p, "start_fehler")
end)

local free = {} -- diese Aktionen gehen auch in der Lobby
function free.platz_wahl(p, _, diff, size)
	Lobby.choose(p, diff, size)
end
function free.platz_start(p, _, new)
	Lobby.go(p, new)
end
function free.geschichte(_, d)
	d.seen = true
end
function free.testkauf(p, d, id)
	Kasse.test(p, d, id)
end
function free.taeglich(p, d)
	if d.claim then
		return
	end
	d.claim = true
	local day = Kasse.daily(p, d)
	d.claim = nil
	if day then
		tell(p, "tag_geholt", day)
		if g then
			redeem(p)
		else
			tell(p, "post_wartet")
		end
	end
	sendBonus(p)
end
act.geschichte = nil

net.OnServerEvent:Connect(function(p, what, ...)
	local d = P[p]
	local f = type(what) == "string" and (free[what] or (g and act[what]))
	if not (d and f) then
		return
	end
	-- hoechstens 40 Aktionen je Sekunde
	local now = os.clock()
	if now - (d.second or 0) > 1 then
		d.second, d.count = now, 0
	end
	d.count += 1
	if d.count > 40 then
		return
	end
	local ok, err = pcall(f, p, d, ...)
	if not ok then
		warn("Aktion " .. what .. ": " .. tostring(err))
	end
	if what ~= "graben" and not free[what] then
		sendState()
	end
end)

-- ---------- Kommen und Gehen ----------
local function saved() -- was noch als Kapsel herumliegt, zaehlt im Spielstand schon als verkauft
	local s = g:save()
	s.money += Kapseln.value(g)
	return s
end
function store(p, force)
	local d = P[p]
	if d and g and not d.noSave then
		local good = Speicher.save(p, saved(), force or d.force, d)
		if good then
			d.force = nil
		end
		return good
	end
	return true
end
-- Figur an den richtigen Ort stellen und ausruesten
local function placeBody(p)
	local ch = p.Character
	if not (P[p] and ch and ch:FindFirstChild("HumanoidRootPart")) then
		return
	end
	if g then
		ch:PivotTo(CFrame.new(SPOT.start[1], 5, SPOT.start[2]) * CFrame.Angles(0, math.pi / 2, 0))
	else
		ch:PivotTo(Lobby.start * CFrame.new(math.random(-8, 8), 0, math.random(-4, 4)))
	end
	outfit(p)
	sendCarry(p)
end
-- Ein Spieler ist im Spiel: alles schicken, was er sehen muss
local function enter(p)
	local d = P[p]
	if p.UserId == g.leader or not host then
		host = p
	end
	if p.UserId == g.leader and g.trouble then -- sein alter Stand ist unlesbar und bleibt unberuehrt
		d.why, d.noSave = "kaputt", true
	elseif p.UserId == g.leader then
		d.force = g.replace
	end
	local mine = Speicher.pick(d.save)
	if g.fresh and not (mine and mine.run == g.run) then
		d.carry = {}
	end
	if g:setTeam(#Players:GetPlayers()) then
		allHome() -- der Planet waechst, niemand soll darin feststecken
		Welt.pit(g)
	end
	passes()
	net:FireClient(p, "hallo", { seen = d.seen or false, saves = d.why, host = p == host })
	sendState()
	net:FireClient(p, "fabrik", layout())
	net:FireClient(p, "adern", nodes())
	deep(p)
	net:FireClient(p, "kapseln", Kapseln.all(), {}, {})
	placeBody(p)
	hold(p)
	redeem(p)
end
-- Das Spiel beginnt: Stand des Anfuehrers laden oder eine neue Erde
local function begin(conf)
	local save, why = Speicher.load({ UserId = conf.leader })
	local ok, old = pcall(function()
		local data = not conf.new and Speicher.pick(save)
		return data and G.load(data)
	end)
	local new = if ok and old then old else G.new(math.random(1, 1e6), conf.diff)
	if not (ok and old) then
		new.run, new.owner = os.time(), conf.leader
	end
	new.leader = conf.leader
	new.fresh = not (ok and old)
	if not ok then
		warn("Spielstand unlesbar: " .. tostring(old))
		new.trouble = true
	elseif conf.new and not why and save and save.game and save.game.run == conf.old then
		new.replace = conf.old -- genau diese alte Welt wurde in der Lobby zum Ersetzen freigegeben
	end
	new:setTeam(math.max(conf.size, #Players:GetPlayers()))
	Kapseln.clear(nil)
	Welt.pit(new)
	new.news = {}
	g = new
	syncCars()
	seenF, seenN = -1, -1
end
local function toLobby(p)
	placeBody(p)
	net:FireClient(p, "lobby", lobbyInfo(p), Lobby.ranks())
	for i in Lobby.pads do
		net:FireClient(p, "schild", i, Lobby.info(i))
	end
	sendBonus(p)
end
-- Spiel in diesem Server beenden und zurueck in die Lobby (nur Roblox Studio, sonst gibt es eigene Server)
local function finish()
	Kapseln.clear(g)
	for p in P do
		leaveCar(p)
		store(p)
	end
	g, host = nil, nil
	for _, c in cars do
		c.model:Destroy()
	end
	cars = {}
	for p, d in P do
		d.save = Speicher.load(p) or d.save
		d.tool, d.slot = nil, nil
		toLobby(p)
	end
end
function act.lobby(p)
	if Run:IsStudio() then
		return finish()
	end
	store(p)
	local ok = pcall(Lobby.back, p)
	if not ok then
		tell(p, "start_fehler")
	end
end
local function launch(conf, list)
	local own = P[list[1]] and P[list[1]].save
	conf.old = own and own.game and own.game.run
	if Run:IsStudio() then
		begin(conf)
		for p in P do
			enter(p)
		end
	else
		for _, p in list do
			tell(p, "start_los")
		end
		Lobby.send(conf, list)
	end
end

local function welcome(p)
	if P[p] then
		return
	end
	local save, why = Speicher.load(p)
	if P[p] or not p.Parent then -- ist beim Laden schon wieder gegangen
		return
	end
	local d = { carry = (save and save.carry) or {}, seen = save and save.seen, tag = save and save.tag, save = save, why = why, count = 0, noSave = why ~= nil, pass = {} }
	P[p] = d
	for m in d.carry do
		if not C.mat[m] then
			d.carry[m] = nil
		end
	end
	local function body()
		if P[p] and P[p].car then
			leaveCar(p)
		end
		local hum = p.Character and p.Character:WaitForChild("Humanoid", 10)
		if hum then
			hum.BreakJointsOnDeath = false -- sonst zerfaellt der Bagger mit
			hum.Died:Connect(function()
				leaveCar(p)
			end)
		end
		task.wait(0.5)
		placeBody(p)
	end
	p.CharacterAdded:Connect(body)
	p.CharacterRemoving:Connect(function()
		leaveCar(p)
	end)
	Kasse.join(p, d)
	if reserved and not g then
		if loading then
			while loading do
				task.wait(0.1)
			end
		else
			loading = true
			local ok, err = pcall(function()
				begin(Lobby.config(p))
			end)
			loading = false
			if not ok then
				warn("Start: " .. tostring(err))
			end
		end
	end
	if not P[p] then
		return
	end
	if g then
		enter(p)
	else
		toLobby(p)
	end
	if p.Character then
		task.spawn(body)
	end
end

Players.PlayerAdded:Connect(welcome)
Players.PlayerRemoving:Connect(function(p)
	if P[p] then
		leaveCar(p)
		if g and #Players:GetPlayers() <= 1 then
			Kapseln.clear(g)
		end
		store(p)
		P[p] = nil
	end
	if p == host then
		host = nil
		for q in P do
			host = host or q
		end
	end
	if not next(P) then
		g = nil -- alle weg
		for _, c in cars do
			c.model:Destroy()
		end
		cars = {}
	elseif g then
		passes()
	end
end)
for _, p in Players:GetPlayers() do
	task.spawn(welcome, p)
end
game:BindToClose(function()
	if g then
		Kapseln.clear(g)
	end
	local left = 0
	for p in P do
		left += 1
		task.spawn(function()
			store(p)
			left -= 1
		end)
	end
	local t = os.clock()
	while left > 0 and os.clock() - t < 20 do
		task.wait(0.1)
	end
end)

-- ---------- Takt ----------
local tTick, tSend, tState, tSave, tPad, tRank, tPod, tHelp = 0, 0, 0, 0, 0, 0, 0, 0
local function sweep() -- wer an Kapseln vorbeilaeuft, fegt sie ein
	for p, d in P do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root and Kapseln.count > 0 then
			local radius = (if d.car then C.POD.car else C.POD.reach) * (1 + g:effect("besen")) * (if g:has("magnet") then C.MAGNET else 1)
			local n = Kapseln.sweep(root, radius, roomOf(d) - carried(d), d.carry, p.UserId)
			if n > 0 then
				sendCarry(p)
				if not d.car and os.clock() - (d.dug or 0) > 0.8 then
					if d.tool ~= "besen" and d.slot ~= "boeller" then
						d.tool = "besen"
						outfit(p)
					end
					p:SetAttribute("Geraet", "besen")
					p:SetAttribute("Schlag", (p:GetAttribute("Schlag") or 0) % 1000 + 1)
				end
			end
		end
	end
end
-- Automatische Helfer jedes Spielers: Spaten, Drohne, Magnet, Kompass
local function sellAll(p, d)
	local v = 0
	for m, n in d.carry do
		v += g:sell(m, n - g:install(m, n)) -- was die Station braucht, geht zuerst dorthin
	end
	d.carry = {}
	sendCarry(p)
	return math.floor(v)
end
local function helpers()
	local now = os.clock()
	for p, d in P do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local pos = root.Position
			if pos.Y < -560 then -- vom Planeten gefallen
				act.heim(p, d)
			end
			local c = G.cellAt(pos.X, pos.Z)
			-- Spaten, die von selbst neben einem graben
			local n = g.own.autospaten or 0
			if n > 0 and c and g.depth[c] and pos.Y < g:ground(c) + 26 and not heapFull(d) then
				local _, tier = g:toolFor(1, nil, mine(d))
				local i0, k0 = G.at(c)
				for nr = 1, n do
					local best, high = nil, -1e9
					for _ = 1, 14 do
						local i, k = i0 + math.random(-C.AUTO.reach, C.AUTO.reach), k0 + math.random(-C.AUTO.reach, C.AUTO.reach)
						local q = if i >= 1 and i <= G.MAX and k > -G.MAX // 2 and k <= G.MAX // 2 then G.cell(i, k) else nil
						if q and g:canDig(q, tier) and -g.depth[q] > high then
							best, high = q, -g.depth[q]
						end
					end
					if best then
						local x, z = G.pos(best)
						local at, got, mat = Vector3.new(x, g:ground(best), z), {}, g:layer(g.depth[best]).mat
						g.byHand += g:digAt(best, C.AUTO.units * g:power(), tier, C.AUTO.wide, got)
						give(p, d, got, at)
						net:FireAllClients("auto", p, nr, at, mat)
					end
				end
			end
			-- Magnet: Truhen in der Naehe springen von selbst auf
			if g:has("magnet") then
				for q, e in g.chests do
					local x, z = G.pos(q)
					if g:chestOpen(e) and (x - pos.X) ^ 2 + (z - pos.Z) ^ 2 < 24 ^ 2 then
						act.truhe(p, d, q)
						break
					end
				end
			end
			-- volle Ladung abholen
			local load_ = carried(d)
			if d.pass.p_auto and load_ >= math.min(roomOf(d) * 0.5, C.AUTOSELL) and now > (d.sold or 0) then
				d.sold = now + 3
				net:FireClient(p, "kasse", sellAll(p, d), true)
			elseif g:has("drohne") and load_ >= g:room(d.car and d.car.id) * 0.97 and now > (d.drone or 0) then
				d.drone = now + C.DRONE
				net:FireAllClients("drohne", p)
				net:FireClient(p, "kasse", sellAll(p, d))
			end
			if g:has("detektor") or d.pass.p_kompass then
				local q = g:nearChest(pos.X, pos.Z)
				if q then
					local x, z = G.pos(q)
					net:FireClient(p, "kompass", Vector3.new(x, g:ground(q), z), g:chestOpen(g.chests[q]))
				else
					net:FireClient(p, "kompass")
				end
			end
		end
	end
end
local function ranking() -- Zeit stoppen, sobald die erste Erde weg ist
	if g.empty and g.earth == 1 and not g.finish then
		g.finish = math.floor(g.time)
		if not g.test then
			for p in P do
				task.spawn(Rang.submit, g.diff, g.paid == true, p.UserId, g.finish)
			end
		end
		net:FireAllClients("sag", "zeit_da", g.finish)
	end
end
Run.Heartbeat:Connect(function(dt)
	if not g then
		if reserved then
			return
		end
		tPad += dt
		if tPad >= 0.2 then
			tPad = 0
			Lobby.step(net, launch)
		end
		tRank += dt
		if tRank > 60 then
			tRank = 0
			task.spawn(function()
				local list = Lobby.ranks()
				net:FireAllClients("rang", list)
			end)
		end
		return
	end
	if loading then
		return
	end
	tPod += dt
	if tPod >= 0.12 then
		sweep()
		Kapseln.step(g, tPod)
		tPod = 0
		local a, b, c = Kapseln.news()
		if #a + #b + #c > 0 or had ~= #c then
			had = #c
			net:FireAllClients("kapseln", a, b, c)
		end
	end
	tHelp += dt
	if tHelp >= C.AUTO.every then
		tHelp = 0
		helpers()
	end
	tTick += dt
	if tTick >= 0.1 then
		g:tick(math.min(tTick, 0.5))
		ranking()
		tTick = 0
		if Welt.version ~= seenD then
			seenD = Welt.version
			deep()
		end
		local n, fresh = 0, {}
		for c in g.dirty do
			Welt.cell(g, c)
			g.dirty[c] = nil
			fresh[c] = true
			n += 1
			if n >= 160 then
				break
			end
		end
		if n > 0 then
			deep(nil, fresh)
		end
		for _, e in g.news do
			net:FireAllClients("sag", table.unpack(e))
			if e[1] == "haus_weg" then
				net:FireAllClients("haus_flug")
			end
		end
		g.news = {}
	end
	tSend += dt
	if tSend >= 0.2 then
		tSend = 0
		if g.factory.version ~= seenF then
			seenF = g.factory.version
			net:FireAllClients("fabrik", layout())
		end
		local now = next(g.factory.b) ~= nil
		if now or some then -- einmal leer, damit nichts in der Luft stehen bleibt
			net:FireAllClients("kisten", moving())
		end
		some = now
	end
	tState += dt
	if tState >= 0.5 then
		tState = 0
		sendState()
		local a, w, t = nodes()
		local sum = #a * 1000 + #w + #t * 1e5 + g.nodeVersion * 0.001 + g.earth * 1e7
		if sum ~= seenN then
			seenN = sum
			net:FireAllClients("adern", a, w, t)
		end
	end
	tSave += dt
	if tSave >= C.SAVE_EVERY then
		tSave = 0
		for p in P do
			task.spawn(function()
				if P[p].noSave then
					return -- wurde beim Start schon gesagt
				end
				tell(p, if store(p) then "gespeichert" else "nicht_gespeichert")
			end)
		end
	end
end)
