--!nonstrict
-- Steuerung beim Spieler: Tasten, Maus, Finger, Controller. Schickt nur Wuensche, der Server entscheidet.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Actions = game:GetService("ContextActionService")
local Tween = game:GetService("TweenService")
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

local st, car, room, carry = nil, nil, 12, {}
local digging, digButton, looking = false, false, false
local before -- Kamera, bevor man zur Station hochsieht
-- Roblox-eigene Fenster aus dem Weg: Spielerliste aus, Chat nach unten links
local function chat(v)
	pcall(function()
		game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Chat, v)
	end)
end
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

local function root()
	return me.Character and me.Character:FindFirstChild("HumanoidRootPart")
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
		U.pad.Visible = not v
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
		U.open(if id == "figur" then "up" else id, st, net, id == "figur")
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
		net:FireServer("heim")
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
local function reach()
	return if car then C.CAR[car].reach else C.REACH + (st and (st.ups.arm or 0) * C.up.arm.step or 0)
end
local function target(byButton)
	local r = root()
	if not r then
		return nil
	end
	local skip = { cars, workspace:FindFirstChild("Kisten") }
	for _, p in Players:GetPlayers() do
		table.insert(skip, p.Character)
	end
	ray.FilterDescendantsInstances = skip
	local h = hum()
	local feet = r.Position - Vector3.new(0, (h and h.HipHeight or 2) + 1, 0)
	local far = reach()
	local hit
	if byButton then
		local d = r.CFrame.LookVector
		hit = workspace:Raycast(r.Position + d * (far * 0.45) + Vector3.new(0, 6, 0), Vector3.new(0, -60, 0), ray)
	else
		local m = Input:GetMouseLocation()
		local c = workspace.CurrentCamera:ViewportPointToRay(m.X, m.Y)
		hit = workspace:Raycast(c.Origin, c.Direction * 600, ray)
		if hit and (hit.Position - feet).Magnitude > far then
			-- zu weit weg: in dieser Richtung so weit wie moeglich graben
			local d = (hit.Position - feet) * Vector3.new(1, 0, 1)
			if d.Magnitude > 0.1 then
				hit = workspace:Raycast(feet + d.Unit * far * 0.75 + Vector3.new(0, 14, 0), Vector3.new(0, -80, 0), ray)
			end
		end
	end
	if not hit then
		return nil
	end
	local ore = hit.Instance:GetAttribute("Ader")
	if ore then
		local x, z = G.pos(ore)
		return Vector3.new(x, hit.Position.Y, z), B.nodes[ore] and B.nodes[ore].mat
	end
	return hit.Position - hit.Normal * 0.6, nil
end
local nextDig, nextHint = 0, 0
local function matAt(p)
	local y = -p.Y
	for _, l in C.LAYERS do
		if y < l.to then
			return l.mat
		end
	end
	return "tief"
end
local shoulder
local function swing(ch)
	-- Arm schwingen, im Bagger den Ausleger
	local arm = ch:FindFirstChild("RightUpperArm")
	local j = arm and arm:FindFirstChild("RightShoulder")
	if j and j:IsA("Motor6D") then
		shoulder = shoulder or {}
		local base = shoulder[j] or j.C0
		shoulder[j] = base
		j.C0 = base * CFrame.Angles(1.7, 0, 0)
		Tween:Create(j, TweenInfo.new(0.16, Enum.EasingStyle.Back), { C0 = base * CFrame.Angles(0.5, 0, 0) }):Play()
	end
end
local armSpin = {}
local ARMS = { minibagger = "minibagger_arm", bagger = "bagger_arm", schaufelrad = "schaufelrad_dreh" }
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
local function dig()
	if not (digging or digButton) or not st or Bau.on or Story.on or U.isOpen() or os.clock() < nextDig then
		return
	end
	local p, ore = target(digButton)
	if not p then
		return
	end
	if p.X > 0.4 then -- fester Boden bei der Zentrale
		if os.clock() > nextHint then
			nextHint = os.clock() + 6
			U.toast(X.t("nicht_hier"))
		end
		return
	end
	local c = G.cellAt(p.X, p.Z)
	if not c then
		return
	end
	-- gleiche Rechnung wie auf dem Server, nur fuer das Tempo
	local own = setmetatable({ own = st.own, ups = st.ups, tech = st.tech }, G)
	local l = nil
	for _, e in C.LAYERS do
		if -p.Y < e.to then
			l = e
			break
		end
	end
	local tool = if ore then own:oreTool(car) else (own:digWith(l and l.tier or 1, car))
	nextDig = os.clock() + (if tool then own:toolTime(tool) else 0.5)
	net:FireServer("graben", p)
	if tool then
		local mat = ore or matAt(p)
		B.dig(p + Vector3.new(0, 0.8, 0), mat, if car then 12 else 4)
		Ton.play(if ore or mat == "stein" or mat == "tief" then "stein" else "stich")
	end
end

-- ---------- Raketenrucksack ----------
local fuel, tank = 0, 1
local function fly(dt)
	local h, r = hum(), root()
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
local function openWindow(which)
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
		U.open(which, st, net, false)
		U.tab = which
	end
end
local function boom()
	local p = target(U.touch)
	if p and st and not Bau.on then
		net:FireServer("boeller", p)
	end
end
local KEYS = {
	L = function() openWindow(U.shopTab(st)) end,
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
			net:FireServer("heim")
		end
	end,
	F = function()
		if car then
			net:FireServer("aussteigen")
		end
	end,
	G = function() boom() end,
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
	up = KEYS.U, tree = KEYS.K, build = KEYS.B, home = KEYS.Q, leave = KEYS.F, boom = KEYS.G,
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
Input.TouchTapInWorld:Connect(function(pos, used)
	if Bau.on and not used then
		local inset = game:GetService("GuiService"):GetGuiInset()
		Bau.press(pos + inset)
		Bau.release()
	end
end)
local panFrom
Input.TouchPan:Connect(function(_, all, _, phase, used)
	if Bau.on and not used then
		if phase == Enum.UserInputState.Begin then
			panFrom = all
		elseif panFrom then
			Bau.pan(all - panFrom)
			panFrom = all
		end
	end
end)
Input.TouchPinch:Connect(function(_, _, speed)
	if Bau.on then
		Bau.wheel(speed * 0.3)
	end
end)

-- Grabeknopf fuer Handy und Tablet, der Rest steht links
local function pad()
	if U.pad then
		U.pad:Destroy()
		U.pad = nil
	end
	if not U.touch or U.inLobby then
		return
	end
	local d = U.make("TextButton", U.gui, { Name = "Graben", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -230, 1, -40), Size = UDim2.fromOffset(150, 150), BackgroundColor3 = U.COL.violet, BackgroundTransparency = 0.15, Text = X.t("b_dig"), TextSize = 28, Font = Enum.Font.BuilderSansExtraBold, TextColor3 = U.COL.text })
	U.make("UICorner", d, { CornerRadius = UDim.new(0.5, 0) })
	d.InputBegan:Connect(function()
		digButton = true
	end)
	d.InputEnded:Connect(function()
		digButton = false
	end)
	U.pad = d
end
pad()

local function story(after)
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
U.onLanguage = function()
	U.buildHud()
	B.language()
	names()
	pad()
	for _, o in B.b do
		o.signKey = "neu"
	end
	if st then
		U.state(st, car)
		U.load(carry, room)
		U.keys(mode(), st)
	end
	Lobby.redraw()
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	U.fit()
	U.refresh(true)
	Bau.bar()
	if Lobby.on then
		Lobby.redraw()
	end
end)

-- ---------- Nachrichten vom Server ----------
local GOOD = { verkauft = "geld", eingebaut = "bauen", eingefuellt = "bauen", bestellung_fertig = "frei", teil_fertig = "frei", tech_buy = "frei", tech_build = "frei", tech_up = "frei", tech_now = "frei", gekauft = "geld", up_fertig = "geld", haus_weg = "frei", mk_fertig = "frei", boom = "geld", baum = "geld", ziel = "frei", kauf_da = "frei", tag_da = "geld", tag_geholt = "geld", zeit_da = "frei", start_los = "rakete" }
local on = {}
function on.stand(s)
	local first = not st
	local old = st
	st = s
	st.empty = s.empty
	B.beltSpeed = C.BELT * (1 + (s.ups.bandtempo or 0) * C.up.bandtempo.step)
	U.state(s, car)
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
		me.CameraMinZoomDistance = if car == "schaufelrad" then 40 elseif car then 22 else 8
		me.CameraMaxZoomDistance = if car then 90 else 60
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
on.adern = B.ores
function on.sag(key, a, ...)
	if key == "teil_fertig" then
		a = "p_" .. a
	elseif key == "zeit_da" then
		a = X.time(a)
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
	else
		story(function()
			net:FireServer("geschichte")
			hint()
		end)
	end
end
net.OnClientEvent:Connect(function(what, ...)
	if on[what] then
		on[what](...)
	end
end)

-- ---------- Jedes Bild ----------
for _, p in Players:GetPlayers() do
	p:GetAttributeChangedSignal("Schlag"):Connect(function()
		if p.Character then
			swing(p.Character)
		end
	end)
end
Players.PlayerAdded:Connect(function(p)
	p:GetAttributeChangedSignal("Schlag"):Connect(function()
		if p.Character then
			swing(p.Character)
		end
	end)
end)
local tCar, tLook = 0, 0
Run.RenderStepped:Connect(function(dt)
	B.step(dt)
	Ton.step(dt)
	Pods.step(dt)
	Lobby.step(dt)
	U.step(dt)
	Bau.step(dt, Input:GetMouseLocation())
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
	tCar += dt
	if tCar > 0.3 then
		tCar = 0
		wearLamp()
		carPrompts()
	end
end)
