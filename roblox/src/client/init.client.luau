--!nonstrict
-- Steuerung beim Spieler: Tasten, Maus, Finger, Controller. Schickt nur Wuensche, der Server entscheidet.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Actions = game:GetService("ContextActionService")
local C = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local G = require(RS.Shared.Game)
local X = require(RS.Shared.Texts)
local me = Players.LocalPlayer
X.lang = if string.sub(me.LocaleId or "de", 1, 2) == "de" then "de" else "en"
RS:WaitForChild("FertigeModelle")
local net = RS:WaitForChild("Netz")
local Ton = require(script.Ton)
local B = require(script.Bild)
local U = require(script.Ui)
local Bau = require(script.Bau)
local Story = require(script.Story)
local Pods = require(script.Kapseln)
local Lobby = require(script.Lobby)
local A = require(script.Graben)
local Tutor = require(script.Tutor)

local st, car, room, carry = nil, nil, 12, {}
local digging, digButton, looking = false, false, false
local padHit = false -- ganz kurzer Druck auf den Grabeknopf zaehlt auch
local before -- Kamera, bevor man zur Station hochsieht
-- Roblox-eigene Fenster aus dem Weg: Spielerliste aus, Chat nach unten links
local function chat(v)
	pcall(function()
		game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Chat, v)
	end)
end
pcall(function() -- das Handy bleibt quer
	me:WaitForChild("PlayerGui").ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
end)
B.weak = U.touch
pcall(function()
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)
pcall(function()
	local w = game:GetService("TextChatService"):FindFirstChildOfClass("ChatWindowConfiguration")
	w.VerticalAlignment, w.HeightScale = Enum.VerticalAlignment.Bottom, 0.5
end)
-- Mit niedriger Grafikstufe rechnet Roblox ohne Schatten, dann waere dasselbe Licht grell. Handys und schwache
-- Geraete bekommen deshalb dunklere Werte. Am PC startet Roblox niedrig und schaltet nach ein paar Sekunden hoch.
task.spawn(function()
	local L = game:GetService("Lighting")
	local full = { Brightness = L.Brightness, ExposureCompensation = L.ExposureCompensation, Ambient = L.Ambient, OutdoorAmbient = L.OutdoorAmbient }
	L.Brightness, L.ExposureCompensation = 2, -0.1
	L.Ambient, L.OutdoorAmbient = Color3.new(0.27, 0.23, 0.42), Color3.new(0.36, 0.32, 0.55)
	local weak = Input.TouchEnabled and not Input.MouseEnabled
	pcall(function()
		local q = (UserSettings() :: any):GetService("UserGameSettings").SavedQualityLevel.Value
		if q > 0 then -- von Hand eingestellt
			weak = q <= 3
		end
	end)
	if weak then
		return
	end
	task.wait(9)
	game:GetService("TweenService"):Create(L, TweenInfo.new(6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), full):Play()
end)
U.inLobby = true
U.buildHud()
Bau.setup(net, function()
	return st
end)
Tutor.setup(net, function()
	return st
end)

local function root()
	return me.Character and me.Character:FindFirstChild("HumanoidRootPart")
end
local function goHome()
	net:FireServer("heim")
	task.delay(0.15, function() -- Kamera hinter die Figur, mit Blick auf die Erde
		local r = root()
		if r then
			workspace.CurrentCamera.CFrame = CFrame.lookAt(r.Position + Vector3.new(15, 8, 0), r.Position + Vector3.new(0, 1.5, 0))
		end
	end)
end
local function hum()
	return me.Character and me.Character:FindFirstChildOfClass("Humanoid")
end
-- Stirnlampe: in der Grube ist es sonst zu dunkel. Sie leuchtet vor der Figur, auch im Bagger
local function wearLamp()
	local r = root()
	if r and not r:FindFirstChild("Stirnlampe") then
		local a = Instance.new("Attachment")
		a.Name, a.Position = "Stirnlampe", Vector3.new(0, 7, -9)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromHex("ffe2bd"), 46, 1.1, false
		l.Parent = a
		a.Parent = r
	end
end
-- Daumen-Stick auf dem Handy genauso anhalten
local still = false
local function stick()
	pcall(function()
		local c = require(me.PlayerScripts:WaitForChild("PlayerModule", 10)):GetControls()
		if still then
			c:Disable()
		else
			c:Enable()
		end
	end)
end
local function freeze(v) -- im Baumodus bleibt die Figur stehen
	still = v
	task.spawn(stick)
	if v then
		Actions:BindActionAtPriority("Stehen", function()
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward, Enum.PlayerActions.CharacterLeft, Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump)
	else
		Actions:UnbindAction("Stehen")
	end
end
local function mode()
	return if Bau.on then "build" elseif car then "drive" else "walk"
end
Bau.onToggle = function(v)
	freeze(v)
	chat(not v)
	if st then
		U.keys(mode(), st)
	end
	if U.pad then
		U.pad.Visible = not v and not U.talking
	end
end

-- ---------- Feste Orte zum Benutzen ----------
local function spot(s, key, name, run)
	B.prompt(B.point(s[1], 4, s[2]), key, 14, 0, run, name)
end
spot(C.SPOT.verkauf, "e_sell", "w_price", function()
	net:FireServer("verkaufen")
end)
spot(C.SPOT.station, "e_build", "w_station", function()
	net:FireServer("einbauen")
end)
for id, name in { dinge = "w_dinge", maschinen = "w_roboter", figur = "w_figur" } do -- die drei Laeden
	spot({ C.SPOT[id][1], C.SPOT[id][2] + 6 }, "e_shop", name, function()
		U.open("up", st, net, id)
	end)
end
local function high(x, z, y) -- Punkt in der Lobby
	return B.point(C.SPOT.lobby[1] + x, C.SPOT.lobby[2] + y, C.SPOT.lobby[3] + z)
end
B.prompt(high(-42, 26, 4), "e_daily", 15, 0, function()
	U.open("bonus", st, net)
end)
B.prompt(high(42, 26, 4), "e_robux", 15, 0, function()
	U.open("robux", st, net)
end)
for _, p in B.fMisc:GetChildren() do
	if p:IsA("BasePart") then
		p.Transparency = 1
	end
end
local fetch = B.point(C.SPOT.holen[1], 4, C.SPOT.holen[2])
fetch.Transparency = 1
B.prompt(fetch, "e_cars", 12, 0, function()
	net:FireServer("holen")
end).Name = "Prompt"
-- "Figur zuruecksetzen" im Roblox-Menue bringt einen nach Hause, statt den Bagger zu zerlegen
task.spawn(function()
	local e = Instance.new("BindableEvent")
	e.Event:Connect(function()
		goHome()
	end)
	for _ = 1, 20 do
		if pcall(function()
			game:GetService("StarterGui"):SetCore("ResetButtonCallback", e)
		end) then
			break
		end
		task.wait(0.5)
	end
end)
local signs, carSign = {}, nil
local function names()
	for _, s in signs do
		s:Destroy()
	end
	signs = {}
	for _, e in { { C.SPOT.verkauf, "e_sell", U.COL.money }, { C.SPOT.station, "w_station", U.COL.violet }, { C.SPOT.dinge, "w_dinge", U.COL.text, 17 }, { C.SPOT.maschinen, "w_roboter", U.COL.text, 17 }, { C.SPOT.figur, "w_figur", U.COL.text, 17 }, { C.SPOT.holen, "e_cars", U.COL.text } } do
		local p = B.point(e[1][1], e[4] or 9, e[1][2])
		p.Transparency = 1
		local face = B.sign(p, X.t(e[2]), e[3], 2.4, if e[4] then 200 else 150)
		if e[4] then -- von weitem wuerden sich die drei Schilder ueberdecken
			face.MaxDistance = 44
		end
		if e[2] == "e_cars" then
			carSign = face
		end
		table.insert(signs, p)
	end
	for x, key in { [-42] = "w_bonus", [42] = "w_robux" } do
		local p = high(x, 26, 10)
		p.Transparency = 1
		B.sign(p, X.t(key), U.COL.money, 3, 170)
		table.insert(signs, p)
	end
end
names()

-- ---------- Autos ----------
local cars = workspace:WaitForChild("Fahrzeuge")
local seats = {}
local function carPrompts()
	local some = next(seats) ~= nil
	fetch.Prompt.Enabled = some
	if carSign then
		carSign.Enabled = some
	end
	for m, p in seats do
		if not m.Parent then
			p:Destroy()
			seats[m] = nil
		end
	end
	for _, m in cars:GetChildren() do
		if not seats[m] then
			local p = B.point(0, -50, 0)
			p.Transparency = 1
			B.prompt(p, "e_drive", 24, 0, function()
				net:FireServer("einsteigen", m)
			end, m:GetAttribute("Auto"))
			seats[m] = p
		end
	end
	for m, p in seats do
		local free = m:GetAttribute("Frei") and not car
		p.Position = if free then m:GetPivot().Position + Vector3.new(0, 4, 0) else Vector3.new(0, 5000, 0)
	end
end

-- ---------- Graben ----------
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
local function own() -- dieselben Regeln wie auf dem Server
	return setmetatable({ own = st.own, ups = st.ups, tech = st.tech, booms = st.booms }, G)
end
local function mine()
	return if U.bonus.pass.p_stern then { sternenspaten = true } else nil
end
local function reach()
	return if car then C.CAR[car].reach else C.REACH + (st and (st.ups.arm or 0) * C.up.arm.step or 0) + (if U.slot == "laser" then C.tool.laser.far else 0)
end
-- Was liegt vor der Figur oder unter dem Finger?  at = Punkt auf dem Bildschirm, nil = vor der Figur
local function target(at)
	local r, h = root(), hum()
	if not r then
		return nil
	end
	local skip = { cars, workspace:FindFirstChild("Kisten"), workspace:FindFirstChild("Kapseln") }
	for _, p in Players:GetPlayers() do
		table.insert(skip, p.Character)
	end
	ray.FilterDescendantsInstances = skip
	local feet = r.Position - Vector3.new(0, (h and h.HipHeight or 2) + 1, 0)
	local far = reach()
	local hit
	if not at then
		local d = r.CFrame.LookVector * Vector3.new(1, 0, 1)
		d = if d.Magnitude > 0.1 then d.Unit else Vector3.xAxis
		if st and (car or U.slot ~= "boeller") and own():oreTool(car, mine(), U.slot) then -- eine Ader in der Naehe geht vor, dann muss man nicht genau zielen
			local best, near = nil, math.min(far, if car then far else 13)
			for id, o in B.nodes do
				local v = o.m:GetPivot().Position - feet
				local flat = v * Vector3.new(1, 0, 1)
				if flat.Magnitude < near and math.abs(v.Y) < 16 and (flat.Magnitude < 4 or flat.Unit:Dot(d) > 0.35) then
					best, near = id, flat.Magnitude
				end
			end
			if best then
				return B.nodes[best].m:GetPivot().Position + Vector3.new(0, 1, 0), Vector3.yAxis, best
			end
		end
		local out = if car then far * 0.55 elseif U.slot == "boeller" then C.BOOM.throw else math.min(far * 0.45, 7) -- Boeller fliegen weiter weg
		hit = workspace:Raycast(feet + d * out + Vector3.new(0, 16, 0), Vector3.new(0, -90, 0), ray)
	else
		local c = workspace.CurrentCamera:ViewportPointToRay(at.X, at.Y)
		hit = workspace:Raycast(c.Origin, c.Direction * 700, ray)
		if hit and (hit.Position - feet).Magnitude > far then
			-- zu weit weg: in dieser Richtung so weit wie moeglich graben
			local d = (hit.Position - feet) * Vector3.new(1, 0, 1)
			if d.Magnitude > 0.1 then
				hit = workspace:Raycast(feet + d.Unit * far * 0.75 + Vector3.new(0, 16, 0), Vector3.new(0, -100, 0), ray)
			end
		end
	end
	if not hit then
		return nil
	end
	local ore = hit.Instance:GetAttribute("Ader")
	if ore then
		local x, z = G.pos(ore)
		return Vector3.new(x, hit.Position.Y, z), Vector3.yAxis, ore
	end
	return hit.Position, hit.Normal, nil
end
local NEED = { nil, "spaten", "spitzhacke", "bohrer" }
-- Alles, was man ueber diese Stelle wissen muss: Zustand (ja, zu, voll), Text, Werkzeug, Material
-- Ohne genaues Zielen (Handy): Ist das Feld vorn zu hart, nimmt man das naechste in der Naehe, das geht
local function easier()
	local r, h, o = root(), hum(), own()
	if not r or not h then
		return nil
	end
	local feet = r.Position - Vector3.new(0, h.HipHeight + 1, 0)
	local far, best, score = reach(), nil, 1e9
	local d = r.CFrame.LookVector
	for i = 0, 11 do
		local a = i * math.pi / 6
		local v = Vector3.new(math.cos(a), 0, math.sin(a))
		for _, k in { 0.35, 0.6, 0.85 } do
			local q = feet + v * far * k
			local c = G.cellAt(q.X, q.Z)
			if c then
				local x, z = G.pos(c)
				if G.land(B.side, x, z) then
					local deep = B.deep[c] or 0
					local y = G.top(B.side, x, z) - deep
					local l = o:layer(deep)
					local s = far * k * (1.4 - v:Dot(d)) + math.abs(y - feet.Y) * 0.5
					if l and s < score and math.abs(y - feet.Y) < far and o:digWith(l.tier, car, mine(), U.slot) then
						best, score = Vector3.new(x, y, z), s
					end
				end
			end
		end
	end
	return best
end
local look
function look(at, other)
	if not st then
		return nil
	end
	local p, n, ore
	if other then
		p, n = other, Vector3.yAxis
	else
		p, n, ore = target(at)
		local goal = not at and not car and U.slot ~= "boeller" and (Tutor.goal() or A.goal())
		local r = root()
		if goal and r and ((goal - r.Position) * Vector3.new(1, 0, 1)).Magnitude < reach() * 0.9 then
			p, n, ore = goal, Vector3.yAxis, nil -- ueber einem Schatz: genau dort graben
		end
	end
	if not p then
		return nil
	end
	local c = G.cellAt(p.X - n.X * 0.6, p.Z - n.Z * 0.6)
	if not c then
		return nil
	end
	local x, z = G.pos(c)
	if not G.land(B.side, x, z) then
		return nil
	end
	local o = own()
	local e = { p = Vector3.new(x, p.Y, z), n = n, ore = ore, at = p, state = "ja" }
	if not car and U.slot == "boeller" then
		e.state, e.text, e.radius = "boeller", X.t("m_boeller"), C.BOOM.wide * C.CELL * (if st.own.superboeller then C.BOOM.mega else 1)
		return e
	end
	e.fresh = false
	if ore then
		e.tool, e.mat = o:oreTool(car, mine(), U.slot), B.nodes[ore] and B.nodes[ore].mat or "kohle"
		e.radius = 3.4
		if not e.tool then
			e.state, e.text = "zu", X.t("m_zu", "spitzhacke")
		end
	else
		local d = B.deep[c] or 0
		local l = o:layer(d)
		if not l then
			return nil
		end
		e.fresh, e.mat = d < 0.3, l.mat
		e.tool = o:digWith(l.tier, car, mine(), U.slot)
		local wide = if e.tool then e.tool.wide + (if e.tool.id == "loeffel" then 0 else (st.ups.breite or 0)) else 0
		e.radius = (wide + 0.6) * C.CELL
		if not e.tool then
			if not at and not other then
				local q = easier()
				if q then
					return look(nil, q)
				end
			end
			e.state, e.text = "zu", X.t("m_zu", NEED[l.tier] or "bagger")
		end
	end
	if e.state == "ja" and U.full then
		e.state, e.text = "voll", X.t("m_voll")
	end
	return e
end
local nextDig, nextHint = 0, 0
local armSpin = {}
local ARMS = { minibagger = "minibagger_arm", bagger = "bagger_arm", schaufelrad = "schaufelrad_dreh", titan = "titan_arm" }
local function moveArms(dt)
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		for _, c in ch and ch:GetChildren() or {} do
			local id = c:IsA("Model") and c:GetAttribute("Auto")
			local a = id and c:FindFirstChild("Arm")
			if a then
				local e = armSpin[c] or { t = 0, a = 0 }
				armSpin[c] = e
				local n = p:GetAttribute("Schlag") or 0
				if n ~= e.n then
					e.n, e.t = n, 0.7
				end
				e.t = math.max(0, e.t - dt)
				local r
				if id == "schaufelrad" then
					e.a += dt * (if e.t > 0 then 5 else 0)
					r = CFrame.Angles(e.a, 0, 0)
				else
					r = CFrame.Angles(math.sin((0.7 - e.t) / 0.7 * math.pi) * 0.55, 0, 0)
				end
				for _, q in a:GetChildren() do
					local w = q:FindFirstChild("Halt")
					local rest = RS.FertigeModelle[ARMS[id]]:FindFirstChild(q.Name)
					if w and rest then
						e.base = e.base or {}
						e.base[q.Name] = e.base[q.Name] or w.C0 * rest.CFrame:Inverse()
						w.C0 = e.base[q.Name] * r * rest.CFrame
					end
				end
			end
		end
	end
	for m in armSpin do
		if not m.Parent or m.Parent == cars then
			armSpin[m] = nil
		end
	end
end
local function busy()
	return not st or Bau.on or Story.on or U.isOpen() or U.talking or looking or U.inLobby
end
local function throw(e)
	if st.booms < 1 then
		if os.clock() > nextHint then
			nextHint = os.clock() + 3
			U.toast(X.t("keine_boeller"), U.COL.red)
			Ton.play("nein")
		end
		return
	end
	nextDig = os.clock() + 0.75
	A.strike(me.Character, "boeller", 0.6)
	local p = e.at
	task.delay(0.25, function()
		net:FireServer("boeller", p)
		Ton.play("wurf")
	end)
end
local tapAt -- hierhin hat jemand mit dem Finger getippt
local function dig()
	if not (digging or digButton or padHit or tapAt) or busy() or os.clock() < nextDig then
		padHit = padHit and not busy()
		return
	end
	local pad = digButton or padHit
	padHit = false
	local at, tapped = (if pad then nil else tapAt) or (if pad then nil else Input:GetMouseLocation()), tapAt ~= nil
	if pad then
		tapped = false
	end
	tapAt = nil
	if tapped and os.clock() - (U.closedAt or 0) < 0.4 then
		return
	end
	local e = look(at)
	if not e then
		if not tapped and os.clock() > nextHint then -- ein Tipp daneben ist kein Fehler
			nextHint = os.clock() + 6
			U.toast(X.t("nicht_hier"))
		end
		return
	end
	if e.state == "boeller" then
		return throw(e)
	end
	local time = if e.tool then own():toolTime(e.tool) / (if U.bonus.pass.p_tempo then 2 else 1) else 0.6
	nextDig = os.clock() + time
	if not e.tool then
		Ton.play("nein")
		net:FireServer("graben", e.p)
		return
	end
	local id = e.tool.id
	if not car then
		A.strike(me.Character, id, time)
	end
	local style = A.style(id)
	task.delay(time * (if car then 0.25 else A.HIT[style] or 0.3), function() -- erst wenn das Werkzeug den Boden trifft
		net:FireServer("graben", e.p)
		B.dig(e.at + Vector3.new(0, 0.6, 0), e.mat, if car then 14 elseif style == "bohren" or style == "laser" then 3 else 6, e.fresh)
		if style == "laser" and not car then
			A.beam(me.Character, e.at)
		end
		Ton.dig(e.mat, style == "bohren" or style == "laser")
		if car then
			A.kick(if car == "titan" then 0.8 else 0.35)
		elseif style == "hacke" or style == "schaufel" then
			A.kick(0.12)
		end
	end)
end
-- Kreis am Boden: gruen = das kannst du abbauen, rot = dafuer fehlt ein Werkzeug
local tMark, marked, tDots, seenAt = 0, nil, 0, {}
local function dots(dt)
	tDots += dt
	if tDots < 0.25 then
		return
	end
	tDots = 0
	local r, list = root(), {}
	if r and st and not U.inLobby and not busy() and not car and U.slot ~= "boeller" then
		local o, far = own(), 15
		for i = -4, 4 do
			for k = -4, 4 do
				local c = G.cellAt(r.Position.X + i * C.CELL, r.Position.Z + k * C.CELL)
				if c then
					local x, z = G.pos(c)
					local y = G.top(B.side, x, z) - (B.deep[c] or 0)
					if (x - r.Position.X) ^ 2 + (z - r.Position.Z) ^ 2 < far * far and math.abs(y - r.Position.Y) < 14 and G.land(B.side, x, z) then
						local l = o:layer(B.deep[c] or 0)
						if l then
							local s = seenAt[c]
							if not s or s[1] ~= B.deep[c] or os.clock() > s[3] then -- Hoehe nur neu messen, wenn sich etwas geaendert hat
								s = { B.deep[c], B.floor(x, z), os.clock() + 4 }
								seenAt[c] = s
							end
							table.insert(list, { Vector3.new(x, s[2] + 1.1, z), o:digWith(l.tier, nil, mine(), U.slot) ~= nil })
						end
					end
				end
			end
		end
	end
	A.dots(list)
end
local function mark(dt)
	dots(dt)
	tMark += dt
	if tMark > (if U.touch then 0.08 else 0.05) then
		tMark = 0
		marked = nil
		if not busy() and not (Tutor.on and U.isOpen()) then
			marked = look(if U.touch or digButton then nil else Input:GetMouseLocation())
		end
	end
	if marked then
		A.mark(marked.at, marked.n, marked.radius, marked.state, marked.text)
	else
		A.mark(nil)
	end
end

-- ---------- Raketenrucksack ----------
local fuel, tank = 0, 1
local function fly(dt)
	local h, r = hum(), root()
	if h and r and car == "titan" then -- der Riesenroboter fliegt, so lange man will
		local vel = r.AssemblyLinearVelocity
		if h.Jump then
			r.AssemblyLinearVelocity = Vector3.new(vel.X, math.min(52, vel.Y + 320 * dt), vel.Z)
		elseif h.FloorMaterial == Enum.Material.Air and vel.Y < -22 then
			r.AssemblyLinearVelocity = Vector3.new(vel.X, -22, vel.Z)
		end
		return U.fuel(1)
	end
	if not h or not r or not st or not st.own.rakete or car then
		return U.fuel(1)
	end
	tank = C.ROCKET.time * (1 + (st.ups.schub or 0) * C.up.schub.step)
	local air = h.FloorMaterial == Enum.Material.Air
	if not air then
		fuel = tank
	elseif h.Jump and fuel > 0 and r.AssemblyLinearVelocity.Y < C.ROCKET.push then
		fuel -= dt
		local vel = r.AssemblyLinearVelocity
		r.AssemblyLinearVelocity = Vector3.new(vel.X, math.min(C.ROCKET.push, vel.Y + 260 * dt), vel.Z)
		if math.random() < dt * 30 then
			B.burst(r.Position - Vector3.new(0, 2, 0), Color3.fromHex("ffb84d"), 1, -8)
		end
	end
	U.fuel(if air then fuel / tank else 1)
end

-- ---------- Tasten ----------
local function openWindow(which, part)
	if Story.on or (not st and which ~= "robux" and which ~= "bonus" and which ~= "set") then
		return
	end
	if Bau.on then
		Bau.toggle(false)
	end
	if U.isOpen() and U.tab == which then
		U.close()
		U.tab = nil
	else
		U.open(which, st, net, part)
		U.tab = which
	end
end
local function slot(id)
	if st and U.slot ~= id then
		U.slot = id
		net:FireServer("slot", id)
		U.slots(st, car, mine())
		if U.padText then
			U.padText()
		end
		Ton.play("klick")
	end
end
local KEYS = {
	L = function() openWindow("up", "dinge") end,
	K = function() openWindow("tree") end,
	U = function() openWindow("up") end,
	B = function()
		if st and st.tech.band and not car then
			Bau.toggle(not Bau.on)
		elseif st and not st.tech.band then
			U.toast(X.t("bau_gesperrt"))
		end
	end,
	H = function()
		U.controls = not U.controls
		U.keysFor = nil
		U.keys(mode(), st)
	end,
	Q = function()
		if not Bau.on then
			goHome()
		end
	end,
	F = function()
		if car then
			net:FireServer("aussteigen")
		end
	end,
	G = function()
		if st and table.find(U.list or {}, "boeller") then
			slot("boeller")
		end
	end,
	T = function() -- Testgeld, nur in Roblox Studio
		if Run:IsStudio() then
			net:FireServer("testgeld")
		end
	end,
	M = function()
		if Bau.on then
			return
		end
		looking = not looking
		local cam = workspace.CurrentCamera
		if looking then
			before = cam.CFrame
		elseif before then
			cam.CFrame = before -- sonst liegt die Kamera danach im Gras
		end
		cam.CameraType = if looking then Enum.CameraType.Scriptable else Enum.CameraType.Custom
	end,
	R = function()
		if Bau.on then
			Bau.rotate()
		end
	end,
	X = function()
		if Bau.on then
			Bau.pick("remove")
		end
	end,
	V = function()
		if Bau.on then
			Bau.pick("mk")
		end
	end,
}
U.run = { -- die Knoepfe links
	robux = function() openWindow("robux") end,
	bonus = function() openWindow("bonus") end,
	set = function() openWindow("set") end,
	look = KEYS.M, slot = slot,
	up = KEYS.U, tree = KEYS.K, build = KEYS.B, home = KEYS.Q, leave = KEYS.F,
	place = function(id) -- aus dem Maschinen-Laden direkt in den Baumodus
		U.close()
		if car then
			net:FireServer("aussteigen")
		end
		Bau.toggle(true)
		Bau.pick(id)
	end,
}
Input.InputBegan:Connect(function(i, used)
	if Story.on then
		if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.Return then
			Story.next()
		end
		return
	end
	if i.KeyCode == Enum.KeyCode.ButtonR2 then
		digButton = true
		return
	elseif st and (i.KeyCode == Enum.KeyCode.ButtonR1 or i.KeyCode == Enum.KeyCode.ButtonL1) then
		return U.nextSlot(if i.KeyCode == Enum.KeyCode.ButtonR1 then 1 else -1)
	end
	if used or not st then
		return
	end
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		if Bau.on then
			Bau.press(Input:GetMouseLocation())
		else
			digging = true
		end
	elseif i.UserInputType == Enum.UserInputType.Keyboard then
		local f = KEYS[i.KeyCode.Name]
		local nr = i.KeyCode.Value - Enum.KeyCode.One.Value + 1
		if nr >= 1 and nr <= 9 and U.list and U.list[nr] and not car then
			slot(U.list[nr])
		end
		if f and not (looking and i.KeyCode ~= Enum.KeyCode.M) then
			f()
		end
	end
end)
Input.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		digging = false
		Bau.release()
	elseif i.KeyCode == Enum.KeyCode.ButtonR2 then
		digButton = false
	end
end)
Input.InputChanged:Connect(function(i, used)
	if Bau.on and not used then
		if i.UserInputType == Enum.UserInputType.MouseWheel then
			Bau.wheel(i.Position.Z)
		end
	end
end)
-- Finger: im Baumodus zieht einer Baender (oder schiebt das Bild), zwei schieben immer. Beim Graben genuegt ein Tipp auf die Erde.
local fingers, count, first = {}, 0, nil
local function onScreen(i)
	local inset = game:GetService("GuiService"):GetGuiInset()
	return Vector2.new(i.Position.X, i.Position.Y) + inset
end
Input.TouchStarted:Connect(function(i, used)
	if used then
		return
	end
	fingers[i], count = onScreen(i), count + 1
	if Bau.on then
		if count == 1 then
			first = i
			if Bau.drags() then
				Bau.press(fingers[i])
			end
		else
			Bau.cancel()
		end
	end
end)
Input.TouchMoved:Connect(function(i)
	local old = fingers[i]
	if not old then
		return
	end
	local now = onScreen(i)
	fingers[i] = now
	if Bau.on then
		Bau.finger = if i == first then now else Bau.finger
		if count > 1 or not Bau.drags() then
			Bau.pan((now - old) / count)
		end
	end
end)
Input.TouchEnded:Connect(function(i)
	if fingers[i] then
		fingers[i], count = nil, math.max(0, count - 1)
		if i == first then
			first = nil
			if Bau.on then
				Bau.release()
			end
		end
	end
end)
game:GetService("ProximityPromptService").PromptTriggered:Connect(function() -- wer auf „Reden“ oder „Oeffnen“ tippt, graebt damit nicht
	U.closedAt = os.clock()
end)
Input.TouchTapInWorld:Connect(function(pos, used)
	if used then
		return
	end
	for _, o in me:WaitForChild("PlayerGui"):GetGuiObjectsAtPosition(pos.X, pos.Y) do -- ein Knopf lag darunter: das war kein Tipp auf die Erde
		if o.Active or o:IsA("GuiButton") then
			return
		end
	end
	local at = pos + game:GetService("GuiService"):GetGuiInset()
	if Bau.on then
		if not Bau.drags() then
			Bau.press(at)
			Bau.release()
		end
	elseif st and not Story.on and not car and not U.isOpen() and os.clock() - (U.closedAt or 0) > 0.4 then
		tapAt = at
	end
end)
Input.TouchPinch:Connect(function(_, _, speed)
	if Bau.on then
		Bau.wheel(speed * 0.3)
	end
end)

-- Grabeknopf fuer den rechten Daumen, links neben dem Sprungknopf
local function pad()
	if U.pad then
		U.pad:Destroy()
		U.pad, U.padText = nil, nil
	end
	digButton = false
	if not U.touch or U.inLobby then
		return
	end
	local size = math.clamp(92 / U.k, 104, 150)
	local d = U.make("TextButton", U.gui, { Name = "Graben", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -U.jumpX - 6, 1, -10), Size = UDim2.fromOffset(size, size), BackgroundColor3 = U.COL.violet, BackgroundTransparency = 0.12, Text = "", AutoButtonColor = false })
	U.make("UICorner", d, { CornerRadius = UDim.new(0.5, 0) })
	U.edge(d, Color3.fromHex("f3dcff"), 3, 0.2)
	local icon = U.make("TextLabel", d, { Position = UDim2.fromScale(0, 0.1), Size = UDim2.fromScale(1, 0.48), BackgroundTransparency = 1, TextScaled = true, Text = "" })
	local l = U.make("TextLabel", d, { Position = UDim2.fromScale(0.08, 0.58), Size = UDim2.fromScale(0.84, 0.26), BackgroundTransparency = 1, TextScaled = true, Font = Enum.Font.BuilderSansExtraBold, TextColor3 = U.COL.text, Text = "" })
	U.padText = function()
		local b = U.slot == "boeller" and not car
		icon.Text, l.Text = if b then "🧨" else "⛏️", X.t(if b then "b_throw" else "b_dig")
		d.BackgroundColor3 = if b then Color3.fromHex("d9622b") else U.COL.violet
	end
	U.padText()
	local held
	d.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			held, digButton, padHit = i, true, true
			d.Size = UDim2.fromOffset(size * 0.92, size * 0.92)
		end
	end)
	Input.InputEnded:Connect(function(i) -- auch wenn der Daumen vom Knopf gerutscht ist
		if i == held then
			held, digButton = nil, false
			if d.Parent then
				d.Size = UDim2.fromOffset(size, size)
			end
		end
	end)
	U.pad = d
	d.Visible = not U.talking
end
pad()

local function story(after)
	Tutor.closeTalk()
	if Bau.on then
		Bau.toggle(false)
	end
	freeze(true)
	chat(false)
	Story.play(function()
		freeze(false)
		chat(true)
		local r = root()
		if r and not car then -- Blick auf das Gartenhaus, dort wird gegraben
			workspace.CurrentCamera.CFrame = CFrame.lookAt(r.Position + Vector3.new(16, 9, 0), r.Position + Vector3.new(-10, 0, 0))
		end
		if after then
			after()
		end
	end)
end
U.onStory = function()
	story()
end
U.onTutor = function()
	if st then
		Tutor.start()
	end
end
B.onTalk = function()
	if st and not Bau.on then
		U.close()
		Tutor.talk()
	end
end
U.onHud = function()
	Tutor.redraw()
end
U.onLanguage = function()
	U.buildHud()
	B.language()
	names()
	pad()
	for _, o in B.b do
		o.signKey = "neu"
	end
	if st then
		U.state(st, car, mine())
		U.load(carry, room)
		U.keys(mode(), st)
	end
	Lobby.redraw()
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	U.fit()
	U.slotFor = nil
	if st then
		U.slots(st, car, mine())
	end
	pad()
	U.refresh(true)
	Bau.bar()
	if Lobby.on then
		Lobby.redraw()
	end
end)

-- ---------- Nachrichten vom Server ----------
local GOOD = { verkauft = "geld", eingebaut = "bauen", eingefuellt = "bauen", bestellung_fertig = "frei", teil_fertig = "frei", tech_buy = "frei", tech_build = "frei", tech_up = "frei", tech_now = "frei", gekauft = "geld", up_fertig = "geld", haus_weg = "frei", mk_fertig = "frei", boom = "geld", baum = "geld", ziel = "frei", kauf_da = "frei", kauf_ok = "frei", tag_da = "geld", tag_geholt = "geld", zeit_da = "frei", start_los = "rakete" }
local on = {}
function on.stand(s)
	local first = not st
	local old = st
	st = s
	B.side = s.side
	A.autos = s.own.autospaten or 0
	B.beltSpeed = C.BELT * (1 + (s.ups.bandtempo or 0) * C.up.bandtempo.step)
	U.state(s, car, mine())
	U.keys(mode(), s)
	U.refresh(false, s)
	B.station(s.part)
	B.house(s, net)
	if Bau.on then
		Bau.explain()
	end
	if s.empty then
		U.win(s, net)
	else
		U.winOff()
	end
	if first then
		U.load(carry, room)
		if U.padText then
			U.padText()
		end
	end
	if old and old.tech ~= s.tech and Bau.on then
		local a, b = 0, 0
		for _ in old.tech do a += 1 end
		for _ in s.tech do b += 1 end
		if a ~= b then
			Bau.bar()
		end
	end
end
function on.ladung(c, r, id)
	carry, room = c, r
	local was = car
	car = id
	U.load(c, r)
	if st and was ~= car then
		U.keys(mode(), st)
		U.slots(st, car, mine())
		if U.padText then
			U.padText()
		end
		me.CameraMaxZoomDistance = 200 -- zuerst die obere Grenze weit auf, sonst nimmt Roblox die untere nicht an
		me.CameraMinZoomDistance = if car == "titan" then 60 elseif car == "schaufelrad" then 40 elseif car then 22 else 8
		me.CameraMaxZoomDistance = if car == "titan" then 140 elseif car then 90 else 60
		if was and not car then -- nach dem Aussteigen wieder nah an der Figur, sonst haengt die Kamera hoch oben
			me.CameraMaxZoomDistance = 20
			task.delay(0.5, function()
				if not car then
					me.CameraMaxZoomDistance = 60
				end
			end)
		end
	end
end
function on.fabrik(list)
	B.layout(list, net, function(t)
		U.choose(B.list[t] and B.list[t][5], function(m)
			net:FireServer("sortieren", t, m)
		end)
	end)
	U.factoryEmpty = #list < 3
	U.noRobot = true
	for _, e in list do
		if C.build[e[2]].rate then
			U.noRobot = false
		end
	end
	if Bau.on and st then
		Bau.bar()
	end
end
on.kisten = B.moving
on.kapseln = Pods.news
on.schild = Lobby.sign
on.platz = Lobby.pad
on.rang = Lobby.ranks
function on.bonus(b)
	U.bonus = b
	if st then
		U.slots(st, car, mine())
	end
	U.menuFor = nil
	U.menu(st, car)
	U.refresh(true)
end
function on.lobby(info, ranks) -- im Treffpunkt angekommen
	if Bau.on then
		Bau.toggle(false)
	end
	if looking then
		looking = false
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	end
	st, car, carry = nil, nil, {}
	digging, digButton = false, false
	U.close()
	U.winOff()
	U.forget()
	Pods.clear()
	A.reset()
	Tutor.on = false
	Tutor.closeTalk()
	B.reset()
	B.layout({}, net, function() end)
	U.inLobby = true
	U.buildHud()
	pad()
	me.CameraMinZoomDistance, me.CameraMaxZoomDistance = 8, 60
	Lobby.start(net, info.world)
	task.spawn(function() -- Blick auf Startplaetze und Ranglisten, sobald die Figur wirklich dort steht
		for _ = 1, 60 do
			local r = root()
			if r and U.inLobby and math.abs(r.Position.Y - C.SPOT.lobby[2]) < 30 then
				task.wait(0.4)
				workspace.CurrentCamera.CFrame = CFrame.lookAt(r.Position + Vector3.new(0, 11, 24), r.Position + Vector3.new(0, 5, 0))
				return
			end
			task.wait(0.1)
		end
	end)
	Lobby.ranks(ranks)
	if info.saves then
		U.toast(X.t("save_" .. info.saves), U.COL.money)
	end
end
function on.tiefe(list, all)
	if all then
		B.deep = {}
	end
	for i = 1, #list, 2 do
		B.deep[list[i]] = list[i + 1] / 50
	end
end
function on.adern(n, w, c)
	B.ores(n, w)
	A.chests(c, net)
end
on.beute, on.auto, on.drohne, on.kompass = A.loot, A.auto, A.drone, A.compass
function on.kasse(v, small)
	U.cash(v, small)
	Tutor.sold()
end
function on.slot(id)
	U.slot = id
	if st then
		U.slots(st, car, mine())
	end
	if U.padText then
		U.padText()
	end
end
on.neu_da = U.news
function on.truhe_auf(pos, kind, v, rows, who)
	A.opened(pos, kind, v, rows)
	U.cash(v)
	if who ~= me.Name then
		U.toast(X.t("truhe_da", who), U.COL.money)
	end
end
local CASH = { ziel = true, kauf_da = true, tag_da = true, haus_weg = true }
function on.sag(key, a, ...)
	if key == "verkauft" or key == "tech_buy" or key == "gekauft" and C.shop[a] and not C.shop[a].again then
		return -- dafuer gibt es die Muenzen und das grosse Bild
	end
	if CASH[key] then
		local v = if type(a) == "number" then a else (...)
		if type(v) == "number" then
			U.cash(v)
		end
	end
	if key == "teil_fertig" then
		a = "p_" .. a
	elseif key == "zeit_da" then
		a = X.time(a)
	elseif key == "kauf_da" and (...) == 0 then -- ein Kauf ohne Geld darin
		key = "kauf_ok"
	end
	Ton.play(GOOD[key] or (if key == "gespeichert" then "" else "nein"))
	U.toast(X.t(key, a, ...), if key == "verkauft" or key == "boom" or key == "baum" or key == "ziel" or key == "tag_da" or key == "kauf_da" or key == "zeit_da" then U.COL.money elseif GOOD[key] then U.COL.green else U.COL.text)
end
function on.staub(pos, mat)
	B.dig(pos, mat, 3)
end
function on.wurf(p, pos)
	local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	B.throw(if r then r.Position else pos + Vector3.new(0, 20, 0), pos)
end
on.knall = B.bang
on.haus_flug = B.houseFly
function on.neue_erde()
	Pods.clear()
	A.reset()
	B.reset()
	U.winOff()
	U.close()
end
function on.hallo(h)
	Lobby.stop()
	U.close()
	U.inLobby = false
	U.buildHud()
	pad()
	local function hint()
		if not workspace:GetAttribute("Modelle") then
			U.toast(X.t("no_models"), U.COL.red)
		end
		if h.saves then
			U.toast(X.t("save_" .. h.saves), U.COL.money)
		end
	end
	if h.seen then
		hint()
		if st and not st.marks.z_tutor and st.earned < 60 then
			Tutor.start()
		end
	else
		story(function()
			net:FireServer("geschichte")
			hint()
			Tutor.start()
		end)
	end
end
net.OnClientEvent:Connect(function(what, ...)
	if on[what] then
		on[what](...)
	end
end)

-- ---------- Jedes Bild ----------
local function watch(p)
	p:GetAttributeChangedSignal("Schlag"):Connect(function()
		local id = p:GetAttribute("Geraet") or "spaten"
		if p.Character and (p ~= me or id == "besen") and not (C.tool[id] and C.tool[id].car) then -- eigene Stiche laufen schon beim Druecken
			A.strike(p.Character, id, if C.tool[id] then C.tool[id].time else 0.45)
		end
	end)
end
for _, p in Players:GetPlayers() do
	watch(p)
end
Players.PlayerAdded:Connect(watch)
local tCar, tLook = 0, 0
local sticks = true
Run.RenderStepped:Connect(function(dt)
	B.step(dt)
	Ton.step(dt)
	Pods.step(dt)
	Lobby.step(dt)
	U.step(dt)
	if U.touch and sticks == U.isOpen() then -- Laufknopf und Sprungknopf von Roblox liegen sonst ueber dem Fenster und fangen Tipps ab
		sticks = not sticks
		pcall(function()
			game:GetService("GuiService").TouchControlsEnabled = sticks
		end)
	end
	Bau.step(dt, if U.touch then Bau.finger or Vector2.zero else Input:GetMouseLocation())
	Tutor.step(dt)
	if looking and not Bau.on and not Story.on then
		tLook += dt
		local r = root()
		if r then
			workspace.CurrentCamera.CFrame = CFrame.lookAt(r.Position + Vector3.new(0, 14, 26), B.SKY)
		end
	end
	moveArms(dt)
	fly(dt)
	dig()
	mark(dt)
	A.step(dt)
	tCar += dt
	if tCar > 0.3 then
		tCar = 0
		wearLamp()
		carPrompts()
	end
end)
