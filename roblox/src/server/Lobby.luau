--!nonstrict
-- Die Lobby am Himmel: vier Startplaetze, Ranglisten, Tresortruhe, Shop. Von hier geht es im Team in ein eigenes Spiel.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Teleport = game:GetService("TeleportService")
local Memory = game:GetService("MemoryStoreService")
local C = require(RS.Shared.Config)
local Welt = require(script.Parent.Welt)
local Rang = require(script.Parent.Rang)
local L = { pads = {} }
local A = Enum.Material
local MID = Vector3.new(table.unpack(C.SPOT.lobby))
local R = 64
L.start = CFrame.lookAt(MID + Vector3.new(0, 4, 40), MID + Vector3.new(0, 4, 0))

local function light(p, color, range, power)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = Color3.fromHex(color), range, power
	l.Parent = p
end
local function gui(part, face, w, h)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.CanvasSize, g.LightInfluence, g.Brightness = face, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(w, h), 0, 1.2
	g.Name = "Tafel"
	g.Parent = part
	return g
end

function L.build()
	local flat = CFrame.Angles(0, 0, math.pi / 2)
	local deck = Welt.part(Vector3.new(4, R * 2, R * 2), CFrame.new(MID - Vector3.new(0, 2, 0)) * flat, "3a3f66", A.DiamondPlate, { Shape = Enum.PartType.Cylinder, Name = "Lobbyboden" })
	deck.CastShadow = false
	Welt.part(Vector3.new(1, 46, 46), CFrame.new(MID + Vector3.new(0, -0.4, 0)) * flat, "191a38", A.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
	Welt.part(Vector3.new(12, R * 1.5, R * 1.5), CFrame.new(MID - Vector3.new(0, 9, 0)) * flat, "2a2d3f", A.Metal, { Shape = Enum.PartType.Cylinder })
	Welt.part(Vector3.new(3, R * 1.1, R * 1.1), CFrame.new(MID - Vector3.new(0, 15.5, 0)) * flat, "a45cff", A.Neon, { Shape = Enum.PartType.Cylinder, CastShadow = false })
	for i = 1, 40 do -- Rand: Leuchtstreifen, Glasgelaender, unsichtbare Wand
		local a = i / 40 * math.pi * 2
		local cf = CFrame.new(MID) * CFrame.Angles(0, a, 0)
		local len = 2 * math.pi * R / 40 + 0.3
		Welt.part(Vector3.new(len, 0.6, 0.7), cf * CFrame.new(0, 0.2, R - 0.6), "a45cff", A.Neon, { CastShadow = false, CanCollide = false })
		Welt.part(Vector3.new(len, 3.4, 0.3), cf * CFrame.new(0, 1.9, R - 1.2), "bfe8ff", A.Glass, { Transparency = 0.7, CastShadow = false })
		Welt.part(Vector3.new(len, 60, 1), cf * CFrame.new(0, 30, R - 1.2), "ffffff", nil, { Transparency = 1, CanQuery = false })
		if i % 5 == 2 then
			local p = Welt.part(Vector3.new(0.8, 9, 0.8), cf * CFrame.new(0, 4.5, R - 2.4), "dcdde2", A.Metal)
			local ball = Welt.part(Vector3.one * 2, cf * CFrame.new(0, 9.6, R - 2.4), "ffc27a", A.Neon, { Shape = Enum.PartType.Ball, CastShadow = false })
			light(ball, "ffc27a", 38, 0.8)
			p.CanCollide = false
		end
	end
	-- die Beute in der Mitte: eine schwebende Erde, um sie herum der halbfertige Tresor
	local at = MID + Vector3.new(0, 24, 0)
	local sea = Welt.part(Vector3.one * 21, CFrame.new(at), "2b6fd6", A.SmoothPlastic, { Shape = Enum.PartType.Ball, CanCollide = false, Reflectance = 0.12, Name = "Meer" })
	light(sea, "9fd0ff", 50, 0.9)
	local rnd = Random.new(5)
	local ground = workspace.Terrain
	for i = 1, 15 do -- Kontinente aus echtem Gelaende, oben und unten Schnee
		local up = 1 - (i - 0.5) / 15 * 2
		local a = i * 2.4 + rnd:NextNumber(-0.3, 0.3)
		local flat2 = math.sqrt(1 - up * up)
		local v = Vector3.new(math.cos(a) * flat2, up, math.sin(a) * flat2)
		ground:FillBall(at + v * 8.2, rnd:NextNumber(3.4, 4.6), if math.abs(up) > 0.85 then A.Snow elseif i % 4 == 0 then A.Sand elseif i % 5 == 0 then A.Rock else A.Grass)
	end
	for _, n in { "station1", "station6" } do
		local m = Welt.model(n, CFrame.new(at), 0.78)
		m.Name = "Ring"
	end
	-- vier Startplaetze vorn
	for i = 1, 4 do
		local x = (i - 2.5) * 27
		local z = -8 - math.abs(i - 2.5) * -9
		local cf = CFrame.new(MID + Vector3.new(x, 0, z))
		Welt.model("startplatz", cf, 1.35)
		local sign = Welt.part(Vector3.new(15, 6.4, 0.4), cf * CFrame.new(0, 22.5, -4.6), "12132a", A.SmoothPlastic, { CanCollide = false, Transparency = 0.15, CastShadow = false, Name = "Platz" .. i })
		local g = gui(sign, Enum.NormalId.Back, 600, 256)
		local t = Instance.new("TextLabel")
		t.Name, t.Size, t.BackgroundTransparency, t.TextColor3, t.Font, t.TextSize, t.TextWrapped, t.RichText = "Text", UDim2.fromScale(1, 1), 1, Color3.fromHex("f4f1ff"), Enum.Font.BuilderSansExtraBold, 54, true, true
		t.Parent = g
		L.pads[i] = { at = cf.Position, text = t, members = {}, diff = "mittel", size = 4, sign = sign }
	end
	-- Ranglisten im Halbkreis hinten
	L.boards = {}
	for i, d in C.DIFF do
		local a = math.rad(({ -55, -30, 30, 55 })[i])
		local cf = CFrame.new(MID) * CFrame.Angles(0, -a, 0) * CFrame.new(0, 14, -(R - 7))
		Welt.part(Vector3.new(20.6, 21.6, 0.8), cf * CFrame.new(0, 0, -0.5), "a45cff", A.Neon, { CastShadow = false })
		local p = Welt.part(Vector3.new(20, 21, 0.8), cf, "0d0e22", A.SmoothPlastic, { Name = "Rang_" .. d.id })
		L.boards[d.id] = gui(p, Enum.NormalId.Back, 800, 840)
	end
	-- Truhe und Shop
	Welt.model("truhe", CFrame.new(MID + Vector3.new(-42, 0, 26)) * CFrame.Angles(0, 2.4, 0), 1.5)
	Welt.model("laden_figur", CFrame.new(MID + Vector3.new(42, 0, 26)) * CFrame.Angles(0, -2.4, 0), 1.15)
	for _, x in { -42, 42 } do
		local p = Welt.part(Vector3.new(6, 7, 6), CFrame.new(MID + Vector3.new(x, 3.5, 26)), "ffffff", nil, { Transparency = 1 })
		p.Name = if x < 0 then "Truhe" else "Shop"
	end
end

-- Eintraege der Ranglisten an alle schicken; die Schrift macht der Spieler selbst (Sprache)
function L.ranks()
	local out = {}
	for _, d in C.DIFF do
		out[d.id] = { frei = Rang.top(d.id, false), plus = Rang.top(d.id, true) }
	end
	return out
end

-- ---------- Startplaetze ----------
local function onPad(p, pad)
	local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if not r then
		return false
	end
	local v = r.Position - pad.at
	return math.abs(v.Y) < 14 and Vector3.new(v.X, 0, v.Z).Magnitude < 10.5
end
function L.info(i)
	local pad = L.pads[i]
	local names = {}
	for _, p in pad.members do
		table.insert(names, p.Name)
	end
	return { pad = i, diff = pad.diff, size = pad.size, names = names, leader = pad.members[1] and pad.members[1].UserId, wait = pad.go and math.max(0, math.ceil(pad.go - os.clock())) }
end
function L.step(net, launch)
	for i, pad in L.pads do
		local changed = false
		for k = #pad.members, 1, -1 do
			local p = pad.members[k]
			if not p.Parent or not onPad(p, pad) then
				table.remove(pad.members, k)
				if k == 1 then -- wer ausgewaehlt hat, ist weg: nichts von seiner Wahl gilt fuer andere
					pad.go, pad.new = nil, nil
				end
				changed = true
				if p.Parent then
					net:FireClient(p, "platz", nil)
				end
			end
		end
		for _, p in Players:GetPlayers() do
			if not table.find(pad.members, p) and onPad(p, pad) and not pad.busy then
				if #pad.members < math.max(1, pad.size) then
					if #pad.members == 0 then
						pad.diff, pad.size, pad.go = "mittel", 4, nil
					end
					table.insert(pad.members, p)
					changed = true
				elseif (pad.said or 0) < os.clock() then
					pad.said = os.clock() + 4
					net:FireClient(p, "sag", "platz_voll")
				end
			end
		end
		if #pad.members == 0 then
			pad.go = nil
		end
		local wait = pad.go and math.ceil(pad.go - os.clock())
		if changed or wait ~= pad.shown then
			pad.shown = wait
			for _, p in pad.members do
				net:FireClient(p, "platz", L.info(i))
			end
			net:FireAllClients("schild", i, L.info(i))
		end
		if pad.go and os.clock() >= pad.go and not pad.busy then
			pad.busy, pad.go = true, nil
			local list = table.clone(pad.members)
			task.spawn(function()
				local fine, err = pcall(launch, { leader = list[1].UserId, diff = pad.diff, size = #list, new = pad.new }, list)
				if not fine then
					warn("Start: " .. tostring(err))
					for _, p in list do
						net:FireClient(p, "sag", "start_fehler")
					end
				end
				pad.busy = false
			end)
		end
	end
end
function L.padOf(p)
	for i, pad in L.pads do
		if pad.members[1] == p then
			return pad, i
		end
	end
	return nil
end
function L.choose(p, diff, size)
	local pad, i = L.padOf(p)
	if pad and not pad.go and C.diff[diff] and type(size) == "number" and size >= 1 and size <= #C.SIDE and size == math.floor(size) then
		pad.diff, pad.size = diff, math.max(size, #pad.members)
		pad.shown = -1
		return i
	end
end
function L.go(p, new)
	local pad = L.padOf(p)
	if pad and not pad.go and not pad.busy then
		pad.new = new == true
		pad.go = os.clock() + (if #pad.members > 1 then 5 else 2)
	end
end

-- ---------- Weg in den eigenen Server ----------
function L.reserved()
	return not Run:IsStudio() and game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
end
function L.send(conf, list)
	local ok, code, id = pcall(function()
		return Teleport:ReserveServerAsync(game.PlaceId)
	end)
	if not ok then -- aelterer Name derselben Funktion
		ok, code, id = pcall(function()
			return Teleport:ReserveServer(game.PlaceId)
		end)
	end
	if not ok then
		error(code)
	end
	pcall(function()
		Memory:GetHashMap("Runden"):SetAsync(id, conf, 86400)
	end)
	local o = Instance.new("TeleportOptions")
	o.ReservedServerAccessCode = code
	o:SetTeleportData(conf)
	Teleport:TeleportAsync(game.PlaceId, list, o)
end
function L.failed(run) -- Reise abgebrochen, zum Beispiel weil Roblox gerade ueberlastet ist
	Teleport.TeleportInitFailed:Connect(run)
end
function L.back(p)
	Teleport:TeleportAsync(game.PlaceId, { p })
end
-- Was in der Lobby gewaehlt wurde
function L.config(p)
	local conf
	pcall(function()
		conf = Memory:GetHashMap("Runden"):GetAsync(game.PrivateServerId)
	end)
	if type(conf) ~= "table" then
		pcall(function()
			conf = p:GetJoinData().TeleportData
		end)
	end
	conf = if type(conf) == "table" then conf else {}
	local size = tonumber(conf.size) or 1
	return { leader = tonumber(conf.leader) or p.UserId, diff = if C.diff[conf.diff] then conf.diff else "mittel", size = math.clamp(math.floor(size), 1, #C.SIDE), new = conf.new == true, old = conf.old }
end
return L
