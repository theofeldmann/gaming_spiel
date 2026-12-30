--!nonstrict
-- Alles Sichtbare, das sich aendert: Fabrik, Kisten, Roboter, Adern, Station, Staub. Laeuft nur beim Spieler.
local RS = game:GetService("ReplicatedStorage")
local Tween = game:GetService("TweenService")
local C = require(RS.Shared.Config)
local G = require(RS.Shared.Game)
local F = require(RS.Shared.Factory)
local X = require(RS.Shared.Texts)
local Models = require(RS.Shared.Models)
local Ton = require(script.Parent.Ton)
local B = { b = {}, items = {}, robots = {}, nodes = {}, woods = {}, prompts = {}, spin = {}, stripes = {}, info = {} }
local function folder(name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = workspace
	return f
end
B.ground = RaycastParams.new()
B.ground.FilterType = Enum.RaycastFilterType.Include
B.ground.FilterDescendantsInstances = { workspace.Terrain }
local fBuild, fItem, fNode, fMisc = folder("Fabrik"), folder("Kisten"), folder("Adern"), folder("Sonstiges")
B.fMisc = fMisc
local TOP = C.DECK_Y + 2.1 -- Oberkante der Baender

function B.tilePos(t)
	return Vector3.new(C.DECK.x + ((t - 1) % C.DECK.w + 0.5) * C.TILE, C.DECK_Y, ((t - 1) // C.DECK.w + 0.5 - C.DECK.h / 2) * C.TILE)
end
function B.tileAt(p)
	local x, z = math.floor((p.X - C.DECK.x) / C.TILE), math.floor(p.Z / C.TILE + C.DECK.h / 2)
	if x < 0 or z < 0 or x >= C.DECK.w or z >= C.DECK.h then
		return nil
	end
	return z * C.DECK.w + x + 1
end
function B.turn(dir)
	return CFrame.Angles(0, math.pi / 2 - dir * math.pi / 2, 0)
end
-- Hoehe des Bodens an dieser Stelle, auch wenn dort schon tief gegraben ist
B.side = C.SIDE[1]
B.deep = {} -- wie tief jedes Feld ist, genau wie auf dem Server
function B.floor(x, z)
	local from = if x < 0 then G.top(B.side, x, z) + 6 else 10
	local hit = workspace:Raycast(Vector3.new(x, from, z), Vector3.new(0, -C.DEPTH - 24, 0), B.ground)
	return if hit then hit.Position.Y else from - 6
end
local function dirv(d)
	return Vector3.new(F.DX[d], 0, F.DZ[d])
end
function B.part(size, cf, color, material, parent)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material or Enum.Material.SmoothPlastic
	p.Parent = parent or fMisc
	return p
end
local violet, gold = Color3.fromHex("b06bff"), Color3.fromHex("ffc83c")

-- ---------- Benutzen-Knoepfe (E) ----------
function B.prompt(where, key, dist, hold, run, name)
	local p = Instance.new("ProximityPrompt")
	p.RequiresLineOfSight, p.MaxActivationDistance, p.HoldDuration = false, dist, hold or 0
	p.ActionText = X.t(key)
	p:SetAttribute("Text", key)
	if name then
		p:SetAttribute("Name", name)
		p.ObjectText = X.t(name)
	end
	p.Triggered:Connect(run)
	p.Parent = where
	B.prompts[p] = true
	p.Destroying:Connect(function()
		B.prompts[p] = nil
	end)
	return p
end
function B.language()
	for p in B.prompts do
		p.ActionText = X.t(p:GetAttribute("Text"))
		if p:GetAttribute("Name") then
			p.ObjectText = X.t(p:GetAttribute("Name"))
		end
	end
end
function B.point(x, y, z)
	return B.part(Vector3.one, CFrame.new(x, y, z), violet, nil, fMisc)
end

local Touch = game:GetService("UserInputService")
local small = Touch.TouchEnabled and not Touch.MouseEnabled
function B.sign(where, text, color, up, size)
	local g = Instance.new("BillboardGui")
	local k = if small then 0.72 else 1 -- auf dem Handy kleiner und erst von nahem, sonst liegen die Schilder uebereinander
	g.Size, g.StudsOffsetWorldSpace, g.AlwaysOnTop, g.MaxDistance, g.LightInfluence = UDim2.fromOffset((size or 210) * k, 34 * k), Vector3.new(0, up or 8, 0), true, if small then 60 else 130, 0
	local l = Instance.new("TextLabel")
	l.Size, l.BackgroundColor3, l.BackgroundTransparency, l.TextColor3 = UDim2.fromScale(1, 1), Color3.fromHex("12132a"), 0.25, color or Color3.new(1, 1, 1)
	l.Font, l.TextSize, l.Text, l.TextWrapped = Enum.Font.BuilderSansBold, 17 * (if small then 0.8 else 1), text, true
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 9)
	c.Parent = l
	l.Parent = g
	g.Parent = where
	return g, l
end

-- ---------- Gebaeude ----------
local MOVE = { -- drehende Teile: Modell, Ort, Achse, Tempo
	trenner = { { "aufteiler_dreh", Vector3.new(0, 6.6, 0), "y", 3 } },
	brecher = { { "brecher_dreh", Vector3.new(0, 4.44, 0), "x", 6 } },
	mischer = { { "mischer_dreh", Vector3.new(0, 5.27, 0.07), "z", 3 } },
	presse = { { "presse_dreh", Vector3.new(0, 5.27, 0), "press", 4 } },
	walzwerk = { { "walzwerk_dreh", Vector3.new(0, 3.7, 0), "x", 5 }, { "walzwerk_dreh", Vector3.new(0, 5.3, 0), "x", -5 } },
	windrad = { { "windrad_dreh", Vector3.new(0, 16.8, 1.25), "z", 2 } },
}
local function shape(t, e) -- gerades Band oder Kurve?
	local dir = e[3]
	local from = {}
	for d = 0, 3 do
		local n = F.step(t, (d + 2) % 4) -- Nachbar, der in Richtung d hier ankommt
		local o = n and B.list[n]
		if o then
			local id = o[2]
			if (id == "verteiler" or id == "sortierer") and o[3] ~= nil then
				if d ~= (dir + 2) % 4 then
					from[d] = true
				end
			elseif o[3] == d and id ~= "rampe" and id ~= "windrad" then
				from[d] = true
			end
		end
	end
	if from[dir] then
		return "band"
	elseif from[(dir + 1) % 4] and not from[(dir + 3) % 4] then
		return "kurve_l"
	elseif from[(dir + 3) % 4] and not from[(dir + 1) % 4] then
		return "kurve_r"
	end
	return "band"
end

function B.make(id, dir, mk, look)
	local m = Models.get(look or C.build[id].model)
	m.Name = id
	local rot = B.turn(dir)
	for i, e in MOVE[id] or {} do
		local s = Models.get(e[1])
		s.Name = "Dreh" .. i
		s:PivotTo(CFrame.new(e[2]))
		s.Parent = m
	end
	for i = 2, mk or 0 do -- goldene Sterne zeigen die Stufe
		local p = B.part(Vector3.new(0.9, 0.9, 0.3), CFrame.new(-3 + i * 1.2, 3, 2.95) * CFrame.Angles(0, 0, math.pi / 4), gold, Enum.Material.Neon, m)
		p.Name = "Stufe"
	end
	m:PivotTo(rot)
	return m
end

local function drop(t)
	local o = B.b[t]
	if o then
		o.model:Destroy()
		B.b[t] = nil
	end
end
function B.layout(list, net, choose)
	B.list = {}
	for _, e in list do
		B.list[e[1]] = e
	end
	for t in B.b do
		if not B.list[t] then
			drop(t)
		end
	end
	for t, e in B.list do
		local id = e[2]
		local look = if id == "band" then shape(t, e) else nil
		local key = id .. e[3] .. "/" .. e[4] .. (look or "")
		local o = B.b[t]
		if not o or o.key ~= key then
			local new = not o
			drop(t)
			local pos = B.tilePos(t)
			local m = B.make(id, e[3], e[4], look)
			m:PivotTo(CFrame.new(pos) * B.turn(e[3]))
			o = { key = key, id = id, dir = e[3], model = m, pos = pos, t = t }
			if id ~= "band" then
				local hit = B.part(Vector3.new(5.4, 7, 5.4), CFrame.new(pos + Vector3.new(0, 3.5, 0)), violet, nil, m)
				hit.Name, hit.Transparency, hit.CanCollide = "Kasten", 1, id ~= "verteiler" and id ~= "sortierer" and id ~= "zusammen"
				o.hit = hit
				if id == "einwurf" then
					B.prompt(hit, "e_fill", 13, 0, function()
						net:FireServer("einwurf", t)
					end, "einwurf")
				elseif id == "sortierer" then
					o.prompt = B.prompt(hit, "e_sort", 9, 0, function()
						choose(t)
					end, e[5])
				end
			else
				o.stripe = B.part(Vector3.new(2.6, 0.08, 0.35), CFrame.new(pos), Color3.fromHex("7b4fc0"), Enum.Material.Neon, m)
			end
			o.turn = {}
			for i, mv in MOVE[id] or {} do
				local s = m:FindFirstChild("Dreh" .. i)
				table.insert(o.turn, { m = s, at = CFrame.new(pos) * B.turn(e[3]) * CFrame.new(mv[2]), axis = mv[3], speed = mv[4], a = 0 })
			end
			m.Parent = fBuild
			B.b[t] = o
			if new and B.ready then
				Ton.play("bauen")
			end
		end
		if o.prompt and o.prompt:GetAttribute("Name") ~= e[5] then
			o.prompt:SetAttribute("Name", e[5])
			o.prompt.ObjectText = X.t(e[5])
		end
	end
	B.ready = true
end

-- ---------- Kisten auf den Baendern ----------
local pool = {}
local function newItem(mat)
	local list = pool[mat]
	if list and #list > 0 then
		return table.remove(list)
	end
	local d = C.MATS[mat]
	local m = Models.get(d.look, if d.look == "krone" then 1.6 elseif d.baked then 1.15 else 1.25)
	if not d.baked then
		Models.tint(m, Color3.fromHex(d.color), d.metal)
	end
	local p = m:FindFirstChild("haupt")
	p.Name = d.id
	if d.shine and not d.baked then
		p.Material, p.Transparency = Enum.Material.Glass, 0.15
	end
	p.CastShadow = false
	p.Parent = fItem
	return p, p.CFrame
end
local rest = {}
local function release(it)
	pool[it.mat] = pool[it.mat] or {}
	it.p.CFrame = CFrame.new(0, 5000, 0)
	table.insert(pool[it.mat], it.p)
end
local function place(t, p, from)
	local o = B.b[t]
	if not o then
		return nil
	end
	local v = o.pos
	if p <= 0.5 then
		v -= dirv(from) * (0.5 - p) * C.TILE
	elseif o.id == "band" or o.id == "zusammen" then
		v += dirv(o.dir) * (p - 0.5) * C.TILE
	end
	return Vector3.new(v.X, TOP, v.Z)
end
function B.moving(b, robots, info)
	local now = os.clock()
	for i = 0, buffer.len(b) // 7 - 1 do
		local o = i * 7
		local u, t, mat, p, from = buffer.readu16(b, o), buffer.readu16(b, o + 2), buffer.readu8(b, o + 4), buffer.readu8(b, o + 5) / 200, buffer.readu8(b, o + 6)
		local pos = place(t, p, from)
		if pos then
			local it = B.items[u]
			if it and it.mat ~= mat then
				release(it)
				it = nil
			end
			if not it then
				local part, base = newItem(mat)
				if base then
					rest[part] = base
				end
				it = { p = part, mat = mat, a = pos, b = pos }
				B.items[u] = it
			else
				it.a, it.b = it.now or it.b, pos
				if (it.a - it.b).Magnitude > 14 then
					it.a = pos
				end
			end
			it.t, it.seen = now, now
		end
	end
	for u, it in B.items do
		if now - it.seen > 0.35 then
			release(it)
			B.items[u] = nil
		end
	end
	-- Roboter
	local alive = {}
	for _, r in robots do
		local t = r[1]
		alive[t] = true
		local o = B.robots[t]
		local home = B.b[t]
		if home then
			if not o then
				local kind = home.id
				o = { m = Models.get(if kind == "roboter1" then "roboter" else "roboter2", if kind == "roboter3" then 2 else 1), pos = home.pos + Vector3.new(0, 6, 0), look = Vector3.zAxis, id = kind }
				o.m.Parent = fMisc
				B.robots[t] = o
			end
			o.phase, o.time, o.state = r[2], r[4], r[5]
			o.home = home.pos + Vector3.new(0, 4.9, 0)
			if r[3] > 0 and o.cell ~= r[3] or r[2] == "dig" then
				o.cell = r[3]
				local x, z = G.pos(o.cell)
				o.goal = Vector3.new(x, B.floor(x, z), z)
			end
		end
	end
	for t, o in B.robots do
		if not alive[t] then
			o.m:Destroy()
			B.robots[t] = nil
		end
	end
	-- Zustand der Maschinen
	for _, e in info do
		local o = B.b[e[1]]
		if o then
			if o.id == "rampe" then
				o.got = e[2]
			elseif o.id == "einwurf" then
				o.stock = e[2]
			else
				o.busy, o.state = e[2] == 1, e[3]
			end
		end
	end
end

-- Schilder ueber Maschinen, die etwas brauchen
function B.signs()
	for t, o in B.b do
		local key
		if o.id ~= "windrad" and o.id ~= "rampe" and o.id ~= "verteiler" and o.id ~= "sortierer" then
			local n = F.step(t, o.dir)
			local to = n and B.b[n]
			local robot = B.robots[t]
			if not to or to.id == "windrad" or to.id == "einwurf" or ((to.id == "band" or to.id == "zusammen") and (to.dir + 2) % 4 == o.dir) then
				key = "st_pfeil"
			elseif robot and robot.state == "leer" then
				key = "st_leer"
			elseif o.id ~= "band" and (o.state == "stau" or (robot and robot.state == "stau")) then
				o.jam = o.jam or os.clock()
				if os.clock() - o.jam > 8 then -- kurzes Warten auf den Platz am Band ist normal
					key = "st_stau"
				end
			end
			if key ~= "st_stau" and o.state ~= "stau" and not (robot and robot.state == "stau") then
				o.jam = nil
			end
		end
		if o.signKey ~= key then
			o.signKey = key
			if o.sign then
				o.sign:Destroy()
				o.sign = nil
			end
			if key then
				o.sign = B.sign(o.hit or o.model:FindFirstChildWhichIsA("BasePart"), X.t(key), Color3.fromHex("ffd27a"), 7)
			end
		end
	end
end

-- ---------- Erzadern und Pflanzen ----------
function B.ores(nodes, woods)
	local seen = {}
	for _, e in nodes do
		local id = e[1]
		seen[id] = true
		local o = B.nodes[id]
		local size = 0.62 + 0.38 * e[4]
		if not o then
			local x, z = G.pos(id)
			local top = G.top(B.side, x, z)
			local m = Models.get("erz_" .. (string.gsub(e[2], "erz$", "")))
			m:PivotTo(CFrame.new(x, top - e[3] - 0.4, z) * CFrame.Angles(0, id * 1.7, 0))
			local hit = B.part(Vector3.new(4.4, 4, 4.4), CFrame.new(x, top - e[3] + 1.4, z), violet, nil, m)
			hit.Transparency, hit.CanQuery, hit.CanCollide = 1, true, true
			hit:SetAttribute("Ader", id)
			m.Parent = fNode
			o = { m = m, size = 1, mat = e[2] }
			B.nodes[id] = o
			B.sign(hit, X.t(e[2]), Color3.fromHex(if e[2] == "kohle" then "c9c9d6" else C.mat[e[2]].color), 4, 120)
		end
		if math.abs(o.size - size) > 0.03 then
			o.m:ScaleTo(size)
			o.size = size
		end
	end
	for id, o in B.nodes do
		if not seen[id] then
			o.m:Destroy()
			B.nodes[id] = nil
		end
	end
	local alive = {}
	for _, e in woods do
		alive[e[1]] = true
		if not B.woods[e[1]] then
			local x, z = G.pos(e[1])
			local kind = e[2]
			local m = Models.get(if kind <= 3 then "baum" .. kind elseif kind == 4 then "busch" else "blume")
			m:PivotTo(CFrame.new(x, G.top(B.side, x, z) + (if kind <= 3 then 1 else 0), z) * CFrame.Angles(0, e[1], 0))
			m.Parent = fNode
			B.woods[e[1]] = m
		end
	end
	for c, m in B.woods do
		if not alive[c] then
			B.woods[c] = nil
			local x, z = G.pos(c)
			B.burst(Vector3.new(x, G.top(B.side, x, z) + 3, z), Color3.fromHex("57a54e"), 10, 26)
			m:Destroy()
		end
	end
end

-- ---------- Brocken und Staub ----------
local bits, dust = {}, nil
function B.burst(pos, color, n, up)
	for _ = 1, n do
		local e
		for _, x in bits do
			if x.life <= 0 then
				e = x
				break
			end
		end
		if not e then
			if #bits >= (if B.weak then 50 else 110) then
				return
			end
			e = { p = B.part(Vector3.one, CFrame.new(0, 5000, 0), color) }
			table.insert(bits, e)
		end
		e.p.Color = color
		local s = 0.35 + math.random() * 0.95
		e.floor = pos.Y
		e.p.Size = Vector3.new(s, s * 0.8, s)
		e.pos = pos + Vector3.new(math.random() - 0.5, 0.3, math.random() - 0.5) * 2
		e.v = Vector3.new((math.random() - 0.5) * 20, (up or 18) * (0.6 + math.random() * 0.6), (math.random() - 0.5) * 20)
		e.life = 0.7 + math.random() * 0.5
	end
end
local GRASS = Color3.fromHex("5fae52")
function B.dig(pos, mat, much, fresh) -- fresh: hier lag eben noch Rasen
	local color = Color3.fromHex(C.mat[mat].color)
	B.burst(pos, color, much or 5)
	if fresh then
		B.burst(pos, GRASS, 4, 22)
	end
	if not dust then
		local p = B.part(Vector3.one, CFrame.new(pos), color)
		p.Transparency = 1
		dust = Instance.new("ParticleEmitter")
		dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
		dust.Rate, dust.Lifetime, dust.Speed, dust.SpreadAngle = 0, NumberRange.new(0.4, 0.8), NumberRange.new(2, 6), Vector2.new(70, 70)
		dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 6) })
		dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
		dust.Parent = p
	end
	dust.Parent.Position = pos
	dust.Color = ColorSequence.new(color)
	dust:Emit(if (much or 5) > 8 then 10 else 6)
end
function B.throw(from, to)
	local m = Models.get("boeller", 0.8)
	m.Parent = fMisc
	Ton.play("wurf")
	local t0 = os.clock()
	task.spawn(function()
		while os.clock() - t0 < C.BOOM.fuse do
			local k = math.min(1, (os.clock() - t0) / 0.8)
			m:PivotTo(CFrame.new(from:Lerp(to, k) + Vector3.new(0, math.sin(k * math.pi) * 9 + 0.6, 0)) * CFrame.Angles(k * 9, 0, k * 4))
			task.wait()
		end
		m:Destroy()
	end)
end
function B.bang(pos, mega)
	Ton.play("knall")
	local e = Instance.new("Explosion")
	e.BlastPressure, e.BlastRadius, e.DestroyJointRadiusPercent, e.Position = 0, if mega then 24 else 14, 0, pos
	e.Parent = fMisc
	for _, m in { "erde", "lehm", "stein" } do
		B.burst(pos, Color3.fromHex(C.mat[m].color), 10, 42)
	end
end

-- ---------- Raumstation, Gartenhaus ----------
local station, shown = nil, {}
local SKY = Vector3.new(table.unpack(C.SPOT.himmel))
B.SKY = SKY
function B.station(part)
	if not station then
		station = {}
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = Color3.fromHex("c79bff"), 60, 3
		l.Parent = B.part(Vector3.one, CFrame.new(SKY), violet)
	end
	for i = 1, #C.PARTS do
		if (i == 1 or part > i) and not shown[i] then
			shown[i] = true
			local m = Models.get("station" .. i, 3)
			m:PivotTo(CFrame.new(SKY))
			m.Parent = fMisc
			table.insert(station, m)
		end
	end
	if part > 1 and not shown.antenne then
		shown.antenne = true
		local m = Instance.new("Model")
		B.part(Vector3.new(1.4, 40, 1.4), CFrame.new(0, 72, 0), Color3.fromHex("c6cad2"), Enum.Material.Metal, m)
		local ball = B.part(Vector3.new(6, 6, 6), CFrame.new(0, 94, 0), violet, Enum.Material.Neon, m)
		ball.Shape = Enum.PartType.Ball
		m.WorldPivot = CFrame.new()
		m:PivotTo(CFrame.new(SKY))
		m.Parent = fMisc
		table.insert(station, m)
	end
end
local house = {}
function B.house(st, net)
	if st.house == "weg" or st.earth > 1 then
		if house.m and not house.fly then
			house.m:Destroy()
			house.k:Destroy()
			house.talk.Parent:Destroy()
			house.m = nil
		end
		return
	end
	local hx, hy = G.houseSpot(B.side)
	local mid = Vector3.new(hx, hy, 0)
	if house.m and house.mid ~= mid then -- der Planet ist gewachsen
		B.dropHouse()
	end
	if not house.m then
		house = { m = Models.get("gartenhaus"), k = Models.get("krause", 0.95), mid = mid, hook = {} }
		house.m:PivotTo(CFrame.new(mid + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, math.pi / 2, 0))
		house.k:PivotTo(CFrame.new(mid + Vector3.new(6.4, 6.7, -2.9)) * CFrame.Angles(0, math.pi / 2, 0))
		house.m.Parent, house.k.Parent = fMisc, fMisc
		local wall = B.part(Vector3.new(15, 12, 13), CFrame.new(mid + Vector3.new(0, 6, 0)), violet, nil, house.m)
		wall.Transparency, wall.CanCollide = 1, true
		local g, l = B.sign(house.k:FindFirstChildWhichIsA("BasePart"), X.t("k1"), Color3.new(1, 1, 1), 4.6, 260)
		g.MaxDistance = 48
		house.say = l
		house.talk = B.prompt(B.point(mid.X + 9, mid.Y + 5, mid.Z - 2.9), "e_talk", 20, 0, function()
			B.onTalk()
		end, "krause")
	end
	house.say.Text = X.t(if st.house == "kurbeln" then "k4" elseif st.house == "haken" then "k3" elseif st.dug > 4 then "k2" else "k1")
	if st.house == "haken" or st.house == "kurbeln" then
		for i = 1, 4 do
			if not house.hook[i] then
				local p = B.part(Vector3.new(1.6, 1.6, 1.6), CFrame.new(mid + Vector3.new(if i % 2 == 0 then 8.6 else -8.6, 1.4, if i > 2 then 9 else -9)), gold, Enum.Material.Metal)
				p.Shape = Enum.PartType.Ball
				house.hook[i] = { p = p, prompt = B.prompt(p, "e_hook", 14, 0.4, function()
					net:FireServer("haken")
				end, "gartenhaus") }
			end
			local h = house.hook[i]
			local done = st.hooks >= i
			h.prompt.Enabled = not done and st.hooks == i - 1
			h.p.Color = if done then Color3.fromHex("46d07f") else gold
		end
		if not house.crank then
			local p = Models.get("hebel", 1.3)
			p:PivotTo(CFrame.new(mid + Vector3.new(16, 0.2, 9)))
			p.Parent = fMisc
			house.crank = p
			house.crankPrompt = B.prompt(p:FindFirstChild("haupt"), "e_crank", 14, 1.6, function()
				net:FireServer("kurbeln")
			end, "gartenhaus")
		end
		house.crankPrompt.Enabled = st.house == "kurbeln"
		house.m:PivotTo(CFrame.new(mid + Vector3.new(0, 0.6 + st.crank * 1.2, 0)) * CFrame.Angles(0, math.pi / 2, 0))
	end
end
function B.houseFly()
	if not house.m then
		return
	end
	house.fly = true
	house.say.Text = X.t("k5")
	for _, h in house.hook do
		h.p:Destroy()
	end
	if house.crank then
		house.crank:Destroy()
	end
	Ton.play("rakete")
	local h, from = house, house.mid
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 7 do
			local k = ((os.clock() - t0) / 7) ^ 2
			local p = from:Lerp(SKY, k) + Vector3.new(0, 6, 0)
			h.m:PivotTo(CFrame.new(p) * CFrame.Angles(0, math.pi / 2 + k * 6, 0))
			h.k:PivotTo(CFrame.new(p + Vector3.new(9.4, 2, 6)) * CFrame.Angles(0, math.pi / 2, 0))
			task.wait()
		end
		h.m:Destroy()
		h.k:Destroy()
		h.m = nil
	end)
end
function B.dropHouse()
	for _, x in house do -- Haus, Kurbel und Haken
		if typeof(x) == "Instance" then
			x:Destroy()
		end
	end
	for _, h in house.hook or {} do
		h.p:Destroy()
	end
	house = {}
end
function B.reset()
	for _, m in B.woods do
		m:Destroy()
	end
	for _, o in B.nodes do
		o.m:Destroy()
	end
	B.woods, B.nodes = {}, {}
	for _, it in B.items do
		release(it)
	end
	for _, o in B.robots do
		o.m:Destroy()
	end
	B.items, B.robots = {}, {}
	for _, m in station or {} do
		m:Destroy()
	end
	station, shown = station and {}, {}
	B.dropHouse()
end

-- ---------- Jedes Bild ----------
local clock, tSign, tRocket = 0, 0, 0
function B.step(dt)
	clock += dt
	local now = os.clock()
	local parts, cfs = {}, {}
	for _, it in B.items do
		local v = it.a:Lerp(it.b, math.clamp((now - it.t) / 0.21, 0, 1))
		it.now = v
		table.insert(parts, it.p)
		table.insert(cfs, CFrame.new(v) * (rest[it.p] or CFrame.new()))
	end
	local cam = workspace.CurrentCamera.CFrame.Position
	local speed = B.beltSpeed or C.BELT
	for _, o in B.b do
		local close = (o.pos - cam).Magnitude < 260
		if o.stripe and close then
			table.insert(parts, o.stripe)
			local p = (clock * speed) % 1
			local v = o.pos + dirv(o.dir) * (p - 0.5) * C.TILE
			if string.find(o.key, "kurve") then
				v = o.pos + dirv(o.dir) * math.max(0, p - 0.5) * C.TILE
			end
			table.insert(cfs, CFrame.new(v.X, TOP - 0.1, v.Z) * B.turn(o.dir))
		end
		if close then
			for _, s in o.turn do
				if o.busy or o.id == "windrad" then
					s.a += dt * s.speed
				end
				local r = if s.axis == "x" then CFrame.Angles(s.a, 0, 0) elseif s.axis == "y" then CFrame.Angles(0, s.a, 0) elseif s.axis == "z" then CFrame.Angles(0, 0, s.a) else CFrame.new(0, math.abs(math.sin(s.a)) * -1.1, 0)
				s.m:PivotTo(s.at * r)
			end
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	for _, o in B.robots do
		local goal, up = o.home, 0
		if o.phase == "go" or o.phase == "back" then
			local k = math.clamp(o.time / C.ROBOT_WAY, 0, 1)
			if o.phase == "back" then
				k = 1 - k
			end
			goal = o.home:Lerp(o.goal or o.home, k)
			up = math.sin(k * math.pi) * 14
		elseif o.phase == "dig" and o.goal then
			goal = o.goal + Vector3.new(0, math.abs(math.sin(now * 9)) * 0.5, 0)
			if math.random() < dt * 4 then
				B.burst(o.goal, Color3.fromHex(if o.id == "roboter1" then "7a4a2e" else "8b8e98"), 1)
			end
		end
		if goal then
			local p = o.pos:Lerp(goal + Vector3.new(0, up, 0), 1 - math.exp(-7 * dt))
			local flat = Vector3.new(p.X - o.pos.X, 0, p.Z - o.pos.Z)
			if flat.Magnitude > 0.05 then
				o.look = o.look:Lerp(flat.Unit, 1 - math.exp(-5 * dt))
			end
			o.pos = p
			if o.look.Magnitude > 0.01 then
				o.m:PivotTo(CFrame.lookAlong(p, -o.look))
			end
		end
	end
	for _, e in bits do
		if e.life > 0 then
			e.life -= dt
			e.v -= Vector3.new(0, 75 * dt, 0)
			e.pos += e.v * dt
			if e.floor and e.pos.Y < e.floor and e.v.Y < 0 then -- Brocken huepfen noch einmal
				e.pos = Vector3.new(e.pos.X, e.floor, e.pos.Z)
				e.v = Vector3.new(e.v.X * 0.6, -e.v.Y * 0.42, e.v.Z * 0.6)
			end
			e.p.CFrame = if e.life > 0 then CFrame.new(e.pos) * CFrame.Angles(e.life * 9, e.life * 7, 0) else CFrame.new(0, 5000, 0)
		end
	end
	for _, m in station or {} do
		m:PivotTo(CFrame.new(SKY) * CFrame.Angles(0, clock * 0.05, 0))
	end
	tSign += dt
	if tSign > 0.5 then
		tSign = 0
		B.signs()
	end
	tRocket += dt
	if tRocket > 6 then
		tRocket = 0
		for _, o in B.b do
			if o.id == "rampe" and o.got and o.got ~= o.sent then
				o.sent = o.got
				B.rocket(o.pos + Vector3.new(0, 5, 0))
			end
		end
	end
end
function B.rocket(from)
	local m = Models.get("rakete", 0.8)
	m.Parent = fMisc
	Ton.play("rakete")
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 4 do
			local k = ((os.clock() - t0) / 4) ^ 2
			local p = from:Lerp(SKY, k)
			local q = from:Lerp(SKY, k + 0.02)
			local up = Vector3.yAxis:Lerp((q - p).Unit, math.min(1, k * 4))
			m:PivotTo(CFrame.new(p) * CFrame.fromRotationBetweenVectors(Vector3.yAxis, up))
			task.wait()
		end
		m:Destroy()
	end)
end
return B
