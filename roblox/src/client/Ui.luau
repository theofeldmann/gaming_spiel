--!nonstrict
-- Anzeige und Fenster. Nacht und Violett, grosse Schrift, immer nur ein Fenster offen.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Tween = game:GetService("TweenService")
local Input = game:GetService("UserInputService")
local C = require(RS.Shared.Config)
local X = require(RS.Shared.Texts)
local Models = require(RS.Shared.Models)
local Ton = require(script.Parent.Ton)
local G = require(RS.Shared.Game)
local Market = game:GetService("MarketplaceService")
local U = { controls = false, run = {}, bonus = { tag = { ready = false, day = 1 }, pass = {}, studio = false } }
local ROBUX = utf8.char(0xE002)
local function hex(h)
	return Color3.fromHex(h)
end
local COL = { bg = hex("0d0e22"), card = hex("191a38"), card2 = hex("262552"), line = hex("4b4590"), violet = hex("a45cff"), deep = hex("5a2fb0"), text = hex("f4f1ff"), soft = hex("b3b0d6"), money = hex("ffe08a"), green = hex("7df0ae"), red = hex("ff8f8f") }
U.COL = COL
local BOLD, TEXT = Enum.Font.BuilderSansExtraBold, Enum.Font.BuilderSansMedium

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.ZIndexBehavior = "StealTheEarth", false, false, Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
-- Eine Flaeche ueber den ganzen Bildschirm, die alles darin passend vergroessert oder verkleinert
local screen = Instance.new("Frame")
screen.Name, screen.BackgroundTransparency, screen.BorderSizePixel = "Flaeche", 1, 0
screen.Parent = gui
local holder = gui
local scale = Instance.new("UIScale")
scale.Parent = screen
U.gui = screen
gui = screen
U.touch = Input.TouchEnabled and not Input.MouseEnabled -- das Spiel ist zuerst fuers Handy gemacht

local function make(class, parent, props)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	if class == "TextButton" or class == "ImageButton" then -- ein Fingertipp auf einen Knopf graebt nicht zugleich in der Erde dahinter
		local function mine()
			U.closedAt = os.clock()
		end
		o.InputBegan:Connect(mine)
		o.InputEnded:Connect(mine)
	end
	return o
end
U.make = make
local function round(o, r)
	make("UICorner", o, { CornerRadius = UDim.new(0, r or 12) })
	return o
end
local function edge(o, color, w, tr)
	return make("UIStroke", o, { Color = color or COL.line, Thickness = w or 1.5, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function frame(parent, x, y, w, h, color, tr)
	return make("Frame", parent, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or COL.bg, BackgroundTransparency = tr or 0, BorderSizePixel = 0 })
end
local function label(parent, text, size, x, y, w, h, color, font, align)
	return make("TextLabel", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = text, TextSize = size, TextColor3 = color or COL.text, Font = font or TEXT,
		TextXAlignment = align or Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = true,
	})
end
local function button(parent, text, x, y, w, h, color, run)
	local b = make("TextButton", parent, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or COL.deep, Text = text, TextSize = 22, TextColor3 = COL.text, Font = BOLD, AutoButtonColor = true, BorderSizePixel = 0 })
	round(b)
	b.MouseButton1Down:Connect(function() -- solange gedrueckt ist, darf das Fenster nicht neu gebaut werden, sonst geht der Klick verloren
		U.pressed = os.clock()
	end)
	b.Activated:Connect(function()
		U.pressed = nil
		Ton.play("klick")
		run(b)
	end)
	return b
end
U.frame, U.label, U.button, U.round, U.edge = frame, label, button, round, edge

-- Handy: 500 Einheiten hoch, damit alles gross genug fuer den Daumen ist. Am PC passt mehr auf den Schirm.
function U.fit()
	local v = workspace.CurrentCamera.ViewportSize
	local free = holder.AbsoluteSize -- Roblox zieht oben seine eigene Leiste ab
	if free.Y < 10 then
		free = v
	end
	local small = U.touch
	U.k = math.clamp(math.min(free.Y / (if small then 500 else 720), free.X / (if small then 1000 else 1200)), 0.4, 2)
	scale.Scale = U.k
	U.w, U.h = free.X / U.k, free.Y / U.k
	screen.Size = UDim2.fromOffset(U.w, U.h)
	-- der Sprungknopf von Roblox liegt unten rechts und hat eine feste Groesse in Bildpunkten
	local tiny = math.min(v.X, v.Y) <= 500
	U.jumpX, U.jumpY = (if tiny then 100 else 176) / U.k, (if tiny then 95 else 215) / U.k
end
U.fit()
holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(U.fit)

-- ---------- Bildchen aus den 3D-Modellen ----------
local PIC = {
	spaten = "spaten", spitzhacke = "spitzhacke", boeller = "boeller", nachschub = "boeller", hammer = "hammer", bohrer = "bohrer", karre = "karre", rakete = "rucksack", minibagger = "minibagger", bagger = "bagger", schaufelrad = "schaufelrad", roboter1 = "roboter", roboter2 = "roboter2", roboter3 = "roboter2", mini_fahr = "mini_fahr", mini_flug = "mini_flug", besen = "besen",
	loeffel = "loeffel", magnet = "magnet", detektor = "detektor", autospaten = "autospaten", drohne = "drohne", sternenspaten = "sternenspaten", superboeller = "superboeller", laser = "laser", titan = "titan", krause = "krause", truhe = "schatztruhe", krone = "krone",
}
local SIGN = { sack = "🎒", stiefel = "🥾", mk2 = "⭐", mk3 = "🌟", u_handel = "🤝", u_fabrik = "🔧", kraft = "💪", arm = "📏", tempo = "⏱", breite = "↔", platz = "🎒", beine = "🦵", preis = "🤝", rabatt = "🏷", bandtempo = "⏩", maschinen = "⚙", roboter = "🤖", schub = "🔥" }
function U.picture(parent, id, x, y, size)
	local name = PIC[id] or (C.build[id] and C.build[id].model) or (C.mat[id] and C.mat[id].look)
	if SIGN[id] or not name then
		return make("TextLabel", parent, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Text = SIGN[id] or "?", TextSize = size * 0.7, Font = BOLD, TextColor3 = COL.text })
	end
	local v = make("ViewportFrame", parent, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Ambient = hex("9a92c8"), LightColor = hex("fff2dd"), LightDirection = Vector3.new(-1, -1.4, -0.8) })
	local m = Models.get(name)
	if C.mat[id] and not C.mat[id].baked then
		Models.tint(m, hex(C.mat[id].color), C.mat[id].metal)
	end
	m.Parent = v
	local cf, s = m:GetBoundingBox()
	local top = s.Y
	local mid = cf.Position
	if C.build[id] then -- der Sockel steckt im Boden und gehoert nicht aufs Bild
		local high = mid.Y + s.Y / 2
		top = high + 1
		mid = Vector3.new(mid.X, high - top / 2, mid.Z)
	end
	local far = math.max(s.X, top, s.Z) * 1.55
	local cam = make("Camera", v, { FieldOfView = 40, CFrame = CFrame.lookAt(mid + Vector3.new(0.75, 0.62, 1).Unit * far, mid) })
	v.CurrentCamera = cam
	return v
end

-- ---------- Anzeige im Spiel ----------
local hud = make("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
U.hud = hud
local H = {}
local function card(x, y, w, h)
	local f = round(frame(hud, x, y, w, h, COL.bg, 0.18), 14)
	edge(f, COL.line, 1.5, 0.35)
	return f
end
-- Knoepfe oben rechts: Name, Zeichen, Text, Taste
local MENU = { { "robux", "🛒", "b_shop" }, { "up", "💪", "b_up", "U" }, { "tree", "🌳", "b_tree", "K" }, { "build", "🔨", "b_build", "B" }, { "home", "🏠", "b_home", "Q" }, { "bonus", "🎁", "b_bonus" }, { "look", "🛰️", "b_station", "M" }, { "set", "⚙️", "b_set" } }
local BOX = 74
function U.menu(st, car)
	local ready = U.bonus.tag.ready
	local key = X.lang .. tostring(st ~= nil) .. tostring(ready) .. (if st then tostring(st.tech.band) else "")
	if key == U.menuFor or not H.menu then
		return
	end
	U.menuFor = key
	H.menu:ClearAllChildren()
	U.pointed = nil
	H.tap = {}
	local n = 0
	for _, e in MENU do
		if st or e[1] == "robux" or e[1] == "bonus" or e[1] == "set" then
			local gold = e[1] == "robux"
			local b = button(H.menu, "", (n % 4) * (BOX + 6), (n // 4) * (BOX + 6), BOX, BOX, if gold then COL.money else COL.card2, function()
				U.run[e[1]]()
			end)
			b.BackgroundTransparency = if e[1] == "build" and not st.tech.band then 0.55 else 0.08
			round(b, 16)
			edge(b, if gold then hex("fff3c9") else COL.line, 2, 0.2)
			label(b, e[2], 32, 0, 4, BOX, 40, nil, nil, Enum.TextXAlignment.Center)
			local l = label(b, X.t(e[3]), 16, 2, 46, BOX - 4, 24, if gold then hex("3a2500") else COL.text, BOLD, Enum.TextXAlignment.Center)
			l.TextWrapped, l.TextScaled = true, true
			make("UITextSizeConstraint", l, { MaxTextSize = 17, MinTextSize = 9 })
			if e[4] and not U.touch then
				label(b, e[4], 14, BOX - 20, 2, 18, 18, COL.soft, BOLD, Enum.TextXAlignment.Center)
			end
			if e[1] == "bonus" and ready then -- gruener Punkt: Es liegt etwas bereit
				round(frame(b, BOX - 18, 4, 14, 14, COL.green), 7)
			end
			H.tap[e[1]] = b
			n += 1
		end
	end
end
-- Das Tutorial laesst einen Knopf leuchten
function U.point(id)
	if U.pointed == id then
		return
	end
	U.pointed = id
	for k, b in H.tap or {} do
		local s = b:FindFirstChild("Licht")
		if s then
			s:Destroy()
		end
		if k == id then
			make("UIStroke", b, { Name = "Licht", Color = COL.green, Thickness = 6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		end
	end
end

-- ---------- Slots: jedes Geraet und die Boeller ----------
U.slot = "loeffel"
function U.slots(st, car, mine)
	if not H.slots then
		return
	end
	local list = {}
	if st and not car then
		list = setmetatable({ own = st.own, ups = st.ups, tech = st.tech, booms = st.booms }, G):slots(mine)
	end
	if #list > 0 and not table.find(list, U.slot) then
		U.slot = list[1]
	end
	U.list = list
	local key = table.concat(list, ",") .. U.slot .. (if st then st.booms else "") .. tostring(car) .. X.lang
	if key == U.slotFor then
		return
	end
	U.slotFor = key
	H.slots:ClearAllChildren()
	local free = U.w - (if U.touch then 2 * (U.jumpX + 170) else 80)
	if car then
		local b = button(H.slots, "🚪  " .. X.t("c_leave") .. (if U.touch then "" else " (F)"), 0, 0, 260, 64, COL.deep, function()
			U.run.leave()
		end)
		b.TextSize = 24
		edge(b, COL.violet, 2)
		H.slots.Size = UDim2.fromOffset(260, 64)
		return
	end
	local size = math.clamp(math.floor(free / math.max(1, #list)) - 6, 46, 74)
	for i, id in list do
		local on = id == U.slot
		local b = button(H.slots, "", (i - 1) * (size + 6), if on then 0 else 6, size, size, if on then COL.deep else COL.bg, function()
			U.run.slot(id)
		end)
		b.BackgroundTransparency = if on then 0.05 else 0.25
		round(b, 14)
		edge(b, if on then COL.money else COL.line, if on then 4 else 2, if on then 0 else 0.3)
		U.picture(b, id, 3, 3, size - 6)
		if id == "boeller" then
			local c = round(label(b, "×" .. st.booms, 18, size - 40, size - 24, 38, 22, if st.booms > 0 then COL.money else COL.red, BOLD, Enum.TextXAlignment.Center), 8)
			c.BackgroundColor3, c.BackgroundTransparency = COL.bg, 0.2
		elseif not U.touch then
			label(b, tostring(i), 15, 6, 2, 16, 18, COL.soft, BOLD)
		end
	end
	H.slots.Size = UDim2.fromOffset(#list * (size + 6) - 6, size + 6)
end
function U.nextSlot(d) -- Mausrad oder Controller
	local l = U.list or {}
	local i = table.find(l, U.slot)
	if i and #l > 1 then
		U.run.slot(l[(i - 1 + d) % #l + 1])
	end
end

function U.buildHud()
	hud:ClearAllChildren()
	H = {}
	U.pointed, U.slotFor, U.cashAt = nil, nil, nil
	-- oben links: Geld, Rucksack, Ziel
	local a = card(12, 6, 292, 64)
	H.moneyCard = a
	H.money = label(a, "", 38, 58, 0, 226, 42, COL.money, BOLD)
	H.coin = round(frame(a, 12, 11, 36, 36, COL.money), 18)
	edge(H.coin, hex("c98a1a"), 3)
	label(H.coin, "$", 26, 0, 0, 36, 36, hex("8a5a00"), BOLD, Enum.TextXAlignment.Center)
	H.income = label(a, "", 17, 58, 40, 226, 20, COL.soft)
	local c = card(12, 76, 292, 42)
	H.carryCard = c
	label(c, "🎒", 24, 10, 0, 34, 42)
	local bar = round(frame(c, 48, 9, 232, 24, COL.card2), 12)
	H.bar = round(frame(bar, 0, 0, 0, 24, COL.violet), 12)
	H.carry = label(bar, "", 18, 0, 0, 232, 24, COL.text, BOLD, Enum.TextXAlignment.Center)
	H.goalCard = card(12, 124, 292, 84)
	H.goal = label(H.goalCard, "", 18, 14, 4, 266, 76, COL.text)
	H.goal.TextScaled = true
	make("UITextSizeConstraint", H.goal, { MaxTextSize = 19, MinTextSize = 14 })
	-- oben Mitte: Prozentzahl und Zeit
	local p = card(0, 6, 250, 84)
	p.AnchorPoint, p.Position = Vector2.new(0.5, 0), UDim2.new(0.5, -6, 0, 6)
	H.top = p
	label(p, X.t("left"), 15, 0, 2, 250, 18, COL.soft, BOLD, Enum.TextXAlignment.Center)
	H.percent = label(p, "", 34, 0, 16, 250, 38, COL.text, BOLD, Enum.TextXAlignment.Center)
	local pb = round(frame(p, 16, 54, 218, 8, COL.card2), 4)
	H.pbar = round(frame(pb, 0, 0, 218, 8, COL.violet), 4)
	H.time = label(p, "", 15, 0, 63, 250, 20, COL.soft, BOLD, Enum.TextXAlignment.Center)
	if U.inLobby then
		local wide = if U.touch then 420 else 560
		p.Size = UDim2.fromOffset(wide, 84)
		p:ClearAllChildren()
		round(p, 14)
		edge(p, COL.violet, 2)
		label(p, X.t("lobby_head"), 30, 0, 6, wide, 40, COL.money, BOLD, Enum.TextXAlignment.Center)
		label(p, X.t("lobby_d"), if U.touch then 18 else 20, 0, 46, wide, 30, COL.text, nil, Enum.TextXAlignment.Center)
	end
	a.Visible, c.Visible, H.goalCard.Visible = not U.inLobby, not U.inLobby, not U.inLobby
	-- oben rechts: Knoepfe, darunter die Bestellung und auf Wunsch die Tastenliste
	H.menu = make("Frame", hud, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6), Size = UDim2.fromOffset(4 * BOX + 18, 2 * BOX + 6), BackgroundTransparency = 1 })
	U.menuFor = nil
	H.orderCard = card(0, 10, 300, 48)
	H.orderCard.AnchorPoint, H.orderCard.Position = Vector2.new(1, 0), UDim2.new(1, -12, 0, 166)
	label(H.orderCard, X.t("order"), 15, 12, 2, 270, 20, COL.money, BOLD)
	H.order = label(H.orderCard, "", 17, 12, 20, 270, 24, COL.text)
	H.orderCard.Visible = false
	H.keys = card(0, 10, 300, 40)
	H.keys.AnchorPoint, H.keys.Position = Vector2.new(1, 0), UDim2.new(1, -12, 0, 220)
	H.keys.Visible = false
	-- unten Mitte: Slots, darueber der Tank vom Jetpack
	H.slots = make("Frame", hud, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(74, 80), BackgroundTransparency = 1 })
	H.fuel = card(0, 0, 220, 30)
	H.fuel.AnchorPoint, H.fuel.Position, H.fuel.Visible = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -98), false
	label(H.fuel, "🔥", 18, 8, 0, 26, 30)
	H.fuelBar = round(frame(H.fuel, 38, 9, 170, 12, COL.money), 6)
	U.toasts = make("Frame", hud, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 98), Size = UDim2.fromOffset(math.min(620, U.w - 640), 200), BackgroundTransparency = 1 })
	make("UIListLayout", U.toasts, { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center })
	U.keysFor = nil
	if U.inLobby then
		U.menu(nil, nil)
	end
	if U.onHud then
		U.onHud()
	end
end
function U.building(v) -- im Baumodus nur Geld und Ziel zeigen
	H.menu.Visible, H.slots.Visible, H.top.Visible = not v, not v, not v
end
function U.goalShown(v)
	H.goalCard.Visible = v and not U.inLobby
end
function U.fuel(k)
	H.fuel.Visible = k < 1
	H.fuelBar.Size = UDim2.fromOffset(170 * math.clamp(k, 0, 1), 12)
end

-- ---------- Geld kommt herein: Muenzen fliegen, die Zahl zaehlt hoch ----------
local shown, target, coins, quietAt = 0, 0, {}, 0
local function pulse(o, k)
	local s = o:FindFirstChildWhichIsA("UIScale") or make("UIScale", o, {})
	s.Scale = k
	Tween:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end
function U.cash(v, small)
	if not H.moneyCard or v <= 0 or U.inLobby then
		return
	end
	local n = if small then 3 else math.clamp(math.floor(math.log(v + 1, 2)) + 3, 5, 16)
	Ton.money(if small then 2 else n // 2)
	for i = 1, n do
		if #coins < 40 then
			local c = round(frame(gui, 0, 0, 30, 30, COL.money), 15)
			c.AnchorPoint, c.ZIndex, c.Visible = Vector2.new(0.5, 0.5), 25, false
			edge(c, hex("c98a1a"), 3)
			label(c, "$", 20, 0, 0, 30, 30, hex("8a5a00"), BOLD, Enum.TextXAlignment.Center)
			local a = math.random() * math.pi * 2
			table.insert(coins, { o = c, t = -i * 0.045, x = U.w / 2, y = U.h * 0.62, bx = U.w / 2 + math.cos(a) * 130, by = U.h * 0.5 + math.sin(a) * 90 })
		end
	end
	local l = label(gui, "+" .. X.num(v) .. " $", if small then 26 else 46, 0, 0, 500, 60, COL.money, BOLD, Enum.TextXAlignment.Center)
	l.AnchorPoint, l.Position, l.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.62), 26
	make("UIStroke", l, { Thickness = 4, Color = hex("3a2500") })
	pulse(l, 0.3)
	Tween:Create(l, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	task.delay(1.1, function()
		l:Destroy()
	end)
end
local function moveCash(dt)
	for i = #coins, 1, -1 do
		local c = coins[i]
		c.t += dt / 0.62
		if c.t >= 1 then
			table.remove(coins, i)
			c.o:Destroy()
			if H.coin then
				pulse(H.coin, 1.35)
			end
		elseif c.t > 0 then
			local k = c.t
			local q = 1 - k -- erst auseinander, dann ins Geldfeld
			c.o.Visible = true
			c.o.Position = UDim2.fromOffset(q * q * c.x + 2 * q * k * c.bx + k * k * 42, q * q * c.y + 2 * q * k * c.by + k * k * 35)
			c.o.Rotation = k * 260
		end
	end
	if H.money and shown ~= target then
		local d = target - shown
		shown = if math.abs(d) < 0.6 then target else shown + d * math.min(1, dt * 7)
		H.money.Text = X.num(shown) .. " $"
	end
end
-- Die Uhr laeuft beim Spieler weiter, der Server gibt immer wieder die richtige Zeit vor
local clockAt, clockFrom, tClock = 0, nil, 0
function U.step(dt)
	moveCash(dt)
	tClock += dt
	if tClock < 0.25 or not clockFrom or U.inLobby or not H.time then
		return
	end
	tClock = 0
	local st = clockFrom
	local s = "⏱ " .. X.time(st.finish or (st.time + os.clock() - clockAt)) .. " · " .. X.t(st.diff)
	if st.boost > 0 then
		s ..= " · 2× " .. X.time(math.max(0, st.boost - (os.clock() - clockAt)))
	end
	H.time.Text = s
	H.time.TextColor3 = if st.finish then COL.green elseif st.boost > 0 then COL.money else COL.soft
end

local MODES = {}
function MODES.walk(st)
	local l = { { "W A S D", "c_walk" }, { "c_mouse", "c_dig" }, { "E", "c_use" }, { "c_space", "c_jump" } }
	if st.own.rakete then
		table.insert(l, { "c_space", "c_fly" })
	end
	table.insert(l, { "Q", "c_home" })
	if st.booms > 0 or st.own.boeller then
		table.insert(l, { "G", "c_boom", st.booms })
	end
	table.insert(l, { "L", "c_shop" })
	table.insert(l, { "K", "c_tree" })
	table.insert(l, { "U", "c_up" })
	if st.tech.band then
		table.insert(l, { "B", "c_build" })
	end
	table.insert(l, { "M", "c_look" })
	table.insert(l, { "H", "c_hide" })
	return l
end
function MODES.drive()
	return { { "W A S D", "c_drive" }, { "c_mouse", "c_dig" }, { "F", "c_leave" }, { "E", "c_use" }, { "Q", "c_home" }, { "K", "c_tree" }, { "H", "c_hide" } }
end
function MODES.build()
	return { { "c_mouse", "c_place" }, { "R", "c_turn" }, { "X", "c_remove" }, { "V", "c_mk" }, { "W A S D", "c_move" }, { "c_wheel", "c_zoom" }, { "B", "c_done" }, { "H", "c_hide" } }
end
function U.keys(mode, st)
	local list = MODES[mode](st)
	local id = mode .. #list .. X.lang .. tostring(U.controls) .. st.booms
	if id == U.keysFor then
		return
	end
	U.keysFor = id
	local k = H.keys
	for _, c in k:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	k.Visible = U.controls and not U.touch
	k.Size = UDim2.fromOffset(300, 40 + #list * 33)
	label(k, X.t("controls"), 20, 16, 6, 260, 26, COL.violet, BOLD)
	for i, e in list do
		local y = 6 + i * 33
		local cap = round(make("TextLabel", k, { Position = UDim2.fromOffset(12, y), Size = UDim2.fromOffset(104, 27), BackgroundColor3 = COL.card2, Text = X.t(e[1]), TextSize = #X.t(e[1]) > 9 and 13 or 17, Font = BOLD, TextColor3 = COL.text }), 7)
		edge(cap, COL.line, 1)
		label(k, X.t(e[2], e[3]), 17, 126, y, 168, 27, COL.text)
	end
end

function U.state(st, car, mine)
	clockAt, clockFrom = os.clock(), st
	U.menu(st, car)
	U.slots(st, car, mine)
	H.percent.Text = X.percent(st.share)
	Tween:Create(H.pbar, TweenInfo.new(0.4), { Size = UDim2.fromOffset(218 * st.share, 8) }):Play()
	if not U.cashAt then -- gerade erst angekommen: nicht von null hochzaehlen
		U.cashAt = true
		shown = st.money
		H.money.Text = X.num(shown) .. " $"
	elseif st.money > target + 0.5 and os.clock() - quietAt > 4 and st.income > 0.5 then -- die Fabrik verdient: leiser Klang
		quietAt = os.clock()
		Ton.play("muenze", 0.75)
		pulse(H.coin, 1.2)
	end
	target = st.money
	H.income.Text = if st.income > 0.5 then X.t("factory_min", st.income) elseif st.team > 1 then X.t("team_n", st.team) else X.t("earth_n", st.earth)
	if st.demand > st.supply then
		H.income.Text = X.t("power_low")
	end
	H.income.TextColor3 = if st.demand > st.supply then COL.red else COL.soft
	local o = st.order
	H.orderCard.Visible = o ~= nil
	if o then
		H.order.Text = X.num(o.n - o.left) .. " / " .. X.num(o.n) .. " kg " .. X.t(o.mat)
	end
	H.goal.Text = "🎯 " .. U.goal(st)
end
function U.load(carry, room)
	local n = 0
	for _, v in carry do
		n += v
	end
	local endless = room > 1e6
	H.carry.Text = if endless then X.num(n) .. " kg  ∞" else X.t("kg", X.num(n), X.num(room))
	local full = n >= room - 0.1
	Tween:Create(H.bar, TweenInfo.new(0.15), { Size = UDim2.fromOffset(232 * math.clamp(if endless then 0 else n / room, 0, 1), 24), BackgroundColor3 = if full then hex("d98a1a") else COL.violet }):Play()
	if full and not U.full then
		pulse(H.carryCard, 1.12)
	end
	U.carried = n
	U.full = full
end

local function needText(list, max)
	local out = {}
	for _, m in C.MATS do
		if list[m.id] then
			table.insert(out, X.num(math.ceil(list[m.id])) .. " kg " .. X.t(m.id))
		end
	end
	return table.concat(out, ", ", 1, math.min(#out, max or 3))
end
local function missing(st)
	local p, out = C.PARTS[st.part], {}
	if p then
		for m, n in p.need do
			local v = n - (st.partDone[m] or 0)
			if v > 0.01 then
				out[m] = v
			end
		end
	end
	return p, out
end
local PATH = { "sack", "spaten", "karre", "mini_fahr", "spitzhacke", "stiefel", "rakete", "band", "trenner", "roboter1", "hammer", "ofen", "minibagger", "roboter2", "bohrer", "walzwerk", "schmiede", "roboter3", "bagger", "mk2", "schaufelrad", "mk3", "titan" }
function U.goal(st)
	if st.empty then
		return X.t("g_next")
	elseif st.earned < 1 and not U.full then
		return X.t(if U.touch then "g_dig_t" else "g_dig")
	elseif U.full and st.earned < 60 then
		return X.t("g_full")
	elseif st.house == "graben" then
		return X.t("g_house", st.dug, st.dugAll)
	elseif st.house == "haken" then
		return X.t("g_hook", st.hooks)
	elseif st.house == "kurbeln" then
		return X.t("g_crank", st.crank)
	end
	if st.tech.band and U.factoryEmpty then
		return X.t("g_belt")
	end
	if st.tech.roboter1 and U.noRobot and st.money > 600 then
		return X.t("g_robot")
	end
	for _, id in PATH do
		local t = C.tech[id]
		if not st.tech[id] then
			return if st.money >= t.cost then X.t("g_tech", id) else X.t("g_save", id, st.money, t.cost)
		end
	end
	local p, m = missing(st)
	if p then
		return X.t("g_part", X.t("p_" .. p.id), needText(m, 2))
	end
	if st.own.titan then
		return X.t("g_titan")
	end
	return X.t("g_rest")
end

-- Etwas Neues ist da: grosses Bild, das hereinspringt
function U.news(id)
	if not H.top or U.inLobby then
		return
	end
	if U.newsCard then
		U.newsCard:Destroy()
	end
	local f = round(make("Frame", gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(330, 230), BackgroundColor3 = COL.bg, BackgroundTransparency = 0.1, ZIndex = 24, ClipsDescendants = true }), 22)
	U.newsCard = f
	edge(f, COL.money, 4)
	U.picture(f, id, 95, 14, 140)
	label(f, X.t("neu_da", X.t(id)), 27, 10, 156, 310, 64, COL.money, BOLD, Enum.TextXAlignment.Center)
	pulse(f, 0.2)
	Ton.play("frei")
	task.delay(1.9, function()
		if f.Parent then
			Tween:Create(f, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = UDim2.fromOffset(0, 0) }):Play()
			task.wait(0.3)
			f:Destroy()
		end
	end)
end
function U.toast(text, color)
	if not U.toasts or not U.toasts.Parent then
		return
	end
	for _, c in U.toasts:GetChildren() do
		if c:IsA("TextLabel") and c.Text == text then
			return
		end
	end
	local l = round(make("TextLabel", U.toasts, { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 38), BackgroundColor3 = COL.bg, BackgroundTransparency = 0.12, Text = text, TextSize = 19, Font = BOLD, TextColor3 = color or COL.text }), 12)
	if #text > 46 then -- lange Saetze umbrechen, damit sie neben die Knoepfe passen
		l.AutomaticSize, l.TextWrapped = Enum.AutomaticSize.None, true
		l.Size = UDim2.fromOffset(math.min(U.toasts.Size.X.Offset, if U.touch then 470 else 520), if U.touch and #text > 80 then 80 else 58)
	end
	make("UIPadding", l, { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) })
	edge(l, color or COL.violet, 1.5, 0.3)
	local all = 0
	for _, c in U.toasts:GetChildren() do
		if c:IsA("TextLabel") then
			all += 1
		end
	end
	if all > 3 then
		for _, c in U.toasts:GetChildren() do
			if c:IsA("TextLabel") then
				c:Destroy()
				break
			end
		end
	end
	task.delay(2.4 + #text * 0.04, function()
		if l.Parent then
			Tween:Create(l, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
			task.wait(0.4)
			l:Destroy()
		end
	end)
end

-- ---------- Fenster ----------
local win, tab, lastSig
local TABS = { "robux", "up", "tree", "bonus", "station", "price", "set" }
local LOBBY = { "robux", "bonus", "set" }
local lastState, lastNet
function U.isOpen()
	return win ~= nil
end
function U.close()
	if win then
		win:Destroy()
		win, tab, lastSig = nil, nil, nil
		U.closedAt = os.clock() -- derselbe Fingertipp soll nicht auch noch graben
	end
end
local function machine(e) -- was im Maschinen-Laden steht
	return e.robot or C.CAR[e.id] ~= nil
end
local function sig(st) -- nur neu zeichnen, wenn sich etwas Sichtbares geaendert hat
	local n = 0
	local s = ""
	if tab == "tree" then
		for _, t in C.TECH do
			s ..= if st.tech[t.id] then "f" elseif st.money >= t.cost then "b" else "a"
		end
	elseif tab == "robux" or tab == "bonus" then
		for k in U.bonus.pass do
			s ..= k
		end
		s ..= tostring(U.bonus.tag.ready) .. U.bonus.tag.day .. tostring(U.bonus.studio)
		if st then
			s ..= G.pack(st, 1)
			for _, z in C.GOALS do
				s ..= if st.marks[z.id] then "1" else "0"
			end
		end
	elseif tab == "up" then
		for _, b in C.BUILD do
			s ..= (if st.tech[b.tech] then "f" else "z") .. (if st.money >= b.price then "b" else "a")
		end
		for _, e in C.SHOP do
			s ..= (st.own[e.id] or 0) .. (if st.money >= U.priceOf("shop", e, st) then "b" else "a") .. (if e.frei or st.tech[e.after or e.id] then "f" else "z")
		end
		for _, e in C.UPS do
			s ..= (st.ups[e.id] or 0) .. (if st.money >= U.priceOf("up", e, st) then "b" else "a") .. (if not e.tech or st.tech[e.tech] then "f" else "z")
		end
		s ..= st.booms
	elseif tab == "station" then
		s ..= st.part
		for m, v in st.partDone do
			n += v
		end
		s ..= math.floor(n)
	elseif tab == "price" then
		s ..= (st.ups.preis or 0) .. st.earth .. st.part
	end
	return s .. tab .. X.lang .. tostring(Ton.on) .. tostring(Ton.music) .. tostring(U.controls) .. tostring(U.sure) .. tostring(U.pick)
end
function U.priceOf(kind, e, st)
	local off = 1 - (st.ups.rabatt or 0) * C.up.rabatt.step
	if kind == "shop" then
		return math.round(e.price * off * (if e.max then (e.grow or 1.5) ^ (st.own[e.id] or 0) else 1))
	end
	return math.round(e.cost * e.grow ^ (st.ups[e.id] or 0) * off)
end

local PAGES = {}
local function list(parent, w, h)
	local s = make("ScrollingFrame", parent, { Position = UDim2.fromOffset(16, 96), Size = UDim2.fromOffset(w - 32, h - 106), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 8, ScrollBarImageColor3 = COL.violet })
	return s
end
-- Was in einem Geschenk steckt, als Text
function U.gift(e, st)
	local out = {}
	if e.pts then
		table.insert(out, if st then "+" .. X.num(G.pack(st, e.pts)) .. " $" elseif e.pts < 1 then X.t("g_small") else X.t("g_pts", e.pts))
	end
	if e.boost then
		table.insert(out, X.t("g_boost", e.boost))
	end
	if e.boom then
		table.insert(out, X.t("g_boom", e.boom))
	end
	return table.concat(out, ", ")
end
-- Alles auf einer Seite: Figur, Gegenstaende, Maschinen, Fabrik. Oben springt man zum Abschnitt.
local PARTS = { { "figur", "💪", "w_figur" }, { "dinge", "🎒", "w_dinge" }, { "maschinen", "🚜", "w_masch2" }, { "fabrik", "🏭", "w_fabrik2" } }
function PAGES.up(body, st, w, h, net)
	local s = list(body, w, h)
	s.Position, s.Size = UDim2.fromOffset(16, 126), UDim2.fromOffset(w - 32, h - 134)
	local half, y, n = (w - 32 - 12 - 14) / 2, 0, 0
	local jump = {}
	local ROW = 106
	local function head(id, text)
		if n % 2 == 1 then
			y += ROW
		end
		n = 0
		jump[id] = y
		label(s, text, 24, 4, y, w - 80, 38, COL.money, BOLD)
		y += 42
	end
	local function box(id, name, text, pay, ready, run)
		local f = round(frame(s, (n % 2) * (half + 12), y, half, ROW - 10, COL.card), 14)
		edge(f, if ready then COL.violet else COL.line, if ready then 2.5 else 1.5)
		U.picture(f, id, 6, 8, 80)
		local side = math.min(170, half * 0.32)
		local t = label(f, name, 22, 92, 6, half - side - 104, 28, COL.text, BOLD)
		t.TextScaled = true
		make("UITextSizeConstraint", t, { MaxTextSize = 22, MinTextSize = 15 })
		local d = label(f, text, 17, 92, 34, half - side - 104, 58, COL.soft)
		d.TextScaled, d.TextYAlignment = true, Enum.TextYAlignment.Top
		make("UITextSizeConstraint", d, { MaxTextSize = 17, MinTextSize = 13 })
		local b = button(f, pay, half - side - 8, 16, side, 64, if ready then hex("1f8a4c") else COL.card2, run)
		b.TextScaled = true
		make("UITextSizeConstraint", b, { MaxTextSize = 21, MinTextSize = 13 })
		make("UIPadding", b, { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) })
		n += 1
		if n % 2 == 0 then
			y += ROW
		end
	end
	local function ups(figur)
		for _, e in C.UPS do
			if (e.figur == true) == figur and (not e.tech or st.tech[e.tech]) then
				local lvl, price = st.ups[e.id] or 0, U.priceOf("up", e, st)
				local full = lvl >= e.max
				local ready = not full and st.money >= price
				box(e.id, X.t(e.id), X.t(e.id .. "_d") .. " · " .. X.t("level", lvl, e.max), if full then X.t("maxed") elseif ready then X.num(price) .. " $" else X.t("need_more", price - st.money), ready, function()
					if not full then
						net:FireServer("upgrade", e.id)
					end
				end)
			end
		end
	end
	local function goods(machines)
		for pass = 1, 2 do -- erst, was es gibt, dann worauf man sich freuen kann
			for _, e in C.SHOP do
				if machine(e) == machines then
					local own = st.own[e.id] or 0
					local open = e.frei or st.tech[e.after or e.id]
					if pass == 2 and not open and not e.again then
						box(e.id, X.t(e.id), X.t(e.id .. "_d"), "🔒 " .. X.t("locked"), false, function()
							U.pick = e.after or e.id
							U.open("tree", lastState, net)
						end)
					elseif pass == 1 and open then
						if not e.again and own >= (e.max or 1) then
							box(e.id, X.t(e.id) .. (if own > 1 then "  ×" .. own else ""), X.t(e.id .. "_d"), "✔ " .. X.t("robux_owned"), false, function() end)
						elseif not e.again or (st.own[e.after] or 0) > 0 then
							local price = U.priceOf("shop", e, st)
							box(e.id, X.t(e.id) .. (if own > 0 then "  ×" .. own else ""), X.t(e.id .. "_d"), if st.money >= price then X.num(price) .. " $" else X.t("need_more", price - st.money), st.money >= price, function()
								net:FireServer("kaufen", e.id)
							end)
						end
					end
				end
			end
		end
	end
	head("figur", X.t("w_figur"))
	ups(true)
	head("dinge", X.t("w_dinge"))
	goods(false)
	head("maschinen", X.t("w_maschinen"))
	goods(true)
	head("fabrik", X.t("w_fabrik"))
	ups(false)
	for _, b in C.BUILD do
		if st.tech[b.tech] then
			local price = math.round(b.price * (1 - (st.ups.rabatt or 0) * C.up.rabatt.step))
			box(b.id, X.t(b.id), X.t(b.id .. "_d"), if b.id == "band" then X.t("per_meter", math.max(1, math.round(price / C.METER))) else X.t("place_it", X.num(price)), st.money >= price, function()
				U.run.place(b.id)
			end)
		end
	end
	if n % 2 == 1 then
		n += 1
		y += ROW
	end
	button(s, "🌳  " .. X.t("more_tree"), 0, y + 4, math.min(420, half), 56, COL.deep, function()
		U.open("tree", lastState, net)
	end)
	local cw = (w - 32) / #PARTS
	for i, e in PARTS do
		local b = button(body, e[2] .. "  " .. X.t(e[3]), 16 + (i - 1) * cw, 68, cw - 8, 48, COL.card2, function()
			s.CanvasPosition = Vector2.new(0, jump[e[1]])
		end)
		b.TextSize = 20
		edge(b, COL.line, 1.5)
	end
	if U.part and jump[U.part] then
		s.CanvasPosition = Vector2.new(0, jump[U.part])
	end
end
function PAGES.robux(body, st, w, h, net)
	local s = list(body, w, h)
	local col, n = (w - 76) / 3, 0
	for _, e in C.ROBUX do
		if e.nr > 0 or U.bonus.studio then
			local own = U.bonus.pass[e.id]
			local f = round(frame(s, (n % 3) * (col + 12), (n // 3) * 252, col, 240, COL.card), 16)
			edge(f, if e.pass then COL.money else COL.violet, 2)
			label(f, e.icon, 62, 14, 10, 84, 84, nil, nil, Enum.TextXAlignment.Center)
			local t = label(f, X.t(e.id), 26, 108, 12, col - 122, 60, COL.text, BOLD)
			t.TextScaled = true
			make("UITextSizeConstraint", t, { MaxTextSize = 26, MinTextSize = 16 })
			label(f, if e.pts then (if st then X.t("k_geld_d", G.pack(st, e.pts)) else X.t("k_geld_l")) else X.t(e.id .. "_d"), 24, 16, 90, col - 28, 86, COL.text)
			local b = button(f, if own then X.t("robux_owned") elseif e.nr == 0 then X.t("robux_test") .. "  ·  " .. ROBUX .. e.robux else ROBUX .. " " .. e.robux, 16, 182, col - 32, 48, if own then COL.card2 else hex("1f8a4c"), function()
				if own then
					return
				elseif e.nr == 0 then
					net:FireServer("testkauf", e.id)
				elseif e.pass then
					Market:PromptGamePassPurchase(Players.LocalPlayer, e.nr)
				else
					Market:PromptProductPurchase(Players.LocalPlayer, e.nr)
				end
			end)
			b.TextSize = 25
			n += 1
		end
	end
	if n == 0 then
		label(s, X.t("robux_empty"), 24, 0, 20, w - 60, 60, COL.soft)
	end
end
function PAGES.bonus(body, st, w, h, net)
	local s = list(body, w, h)
	local tag = U.bonus.tag
	label(s, X.t("tag_head"), 26, 0, 0, 500, 36, COL.money, BOLD)
	local col = (w - 52) / 7
	for i, e in C.DAILY do
		local now = tag.ready and i == tag.day
		local got = i < tag.day or (i == tag.day and not tag.ready)
		local f = round(frame(s, (i - 1) * col, 42, col - 8, 150, if now then COL.deep else COL.card), 14)
		edge(f, if now then COL.money else COL.line, if now then 3 else 1.5)
		label(f, X.t("tag_tag", i), 20, 0, 6, col - 8, 26, if now then COL.money else COL.soft, BOLD, Enum.TextXAlignment.Center)
		label(f, if got then "✅" elseif e.boost then "🚀" elseif e.boom then "🧨" else "💰", 44, 0, 32, col - 8, 56, nil, nil, Enum.TextXAlignment.Center)
		label(f, U.gift(e, st), 16, 4, 90, col - 16, 56, COL.text, BOLD, Enum.TextXAlignment.Center)
	end
	local b = button(s, X.t(if tag.ready then "tag_hol" else "tag_morgen"), 0, 204, math.min(420, w - 60), 52, if tag.ready then hex("1f8a4c") else COL.card2, function()
		if U.bonus.tag.ready then
			net:FireServer("taeglich")
		end
	end)
	b.TextSize = 24
	label(s, X.t("ziel_head"), 26, 0, 276, w - 60, 36, COL.violet, BOLD)
	local half = (w - 72) / 2
	for i, z in C.GOALS do
		local got = st and st.marks[z.id]
		local n = i - 1
		local f = round(frame(s, (n % 2) * (half + 12), 320 + (n // 2) * 72, half, 64, if got then COL.card2 else COL.card))
		edge(f, if got then COL.green else COL.line, 1.5)
		label(f, if got then "✅" else "🎯", 28, 12, 0, 44, 64)
		label(f, X.t(z.id), 21, 62, 4, half - 74, 30, if got then COL.green else COL.text, BOLD)
		label(f, U.gift(z, st), 17, 62, 33, half - 74, 26, COL.soft)
	end
end
local treeAt = Vector2.zero
function PAGES.tree(body, st, w, h, net)
	local ch, gx, gy, left = 84, 14, 16, 96
	local cw = math.clamp(math.floor((w - 40 - left) / 7 - gx), 158, 190) -- alle sieben Spalten passen nebeneinander
	local s = make("ScrollingFrame", body, { Position = UDim2.fromOffset(14, 68), Size = UDim2.fromOffset(w - 28, h - 160), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(left + 7 * (cw + gx), 6 * (ch + gy)), ScrollBarThickness = 8, ScrollBarImageColor3 = COL.violet, ScrollingDirection = Enum.ScrollingDirection.XY, CanvasPosition = treeAt })
	s:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		treeAt = s.CanvasPosition
	end)
	local foot = round(frame(body, 14, h - 86, w - 28, 76, COL.card), 14)
	edge(foot, COL.line, 1.5)
	local info = label(foot, X.t("tree_sub"), 19, 16, 4, w - 330, 68, COL.text)
	info.TextScaled = true
	make("UITextSizeConstraint", info, { MaxTextSize = 20, MinTextSize = 14 })
	local go = button(foot, "", w - 28 - 288, 8, 280, 60, hex("1f8a4c"), function()
		if U.pick then
			net:FireServer("skill", U.pick)
		end
	end)
	go.Visible = false
	local marks = {}
	local at = {}
	for _, t in C.TECH do
		at[t.id] = Vector2.new(left + t.x * (cw + gx) + cw / 2, t.y * (ch + gy) + ch / 2)
	end
	for y = 0, 5 do
		label(s, X.t("row" .. y), 17, 0, y * (ch + gy), left - 8, ch, COL.soft, BOLD)
	end
	for _, t in C.TECH do
		for _, a in t.after do
			local p, q = at[a], at[t.id]
			local d = q - p
			local on = st.tech[t.id]
			make("Frame", s, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((p.X + q.X) / 2, (p.Y + q.Y) / 2), Size = UDim2.fromOffset(d.Magnitude, if on then 5 else 3), Rotation = math.deg(math.atan2(d.Y, d.X)), BackgroundColor3 = if on then COL.violet else COL.line, BackgroundTransparency = if on then 0 else 0.4, BorderSizePixel = 0, ZIndex = 1 })
		end
	end
	for _, t in C.TECH do
		local open = true
		for _, a in t.after do
			open = open and st.tech[a]
		end
		local state = if st.tech[t.id] then "frei" elseif not open then "zu" elseif st.money >= t.cost then "bereit" else "arm"
		local c = at[t.id]
		local f = round(make("TextButton", s, { Position = UDim2.fromOffset(c.X - cw / 2, c.Y - ch / 2), Size = UDim2.fromOffset(cw, ch), Text = "", AutoButtonColor = true, BorderSizePixel = 0, ZIndex = 2, BackgroundColor3 = if state == "bereit" then COL.deep elseif state == "frei" then COL.card2 else COL.card }))
		edge(f, if state == "bereit" then hex("f3dcff") elseif state == "frei" then COL.violet else COL.line, if state == "bereit" then 3 else 1.5, if state == "zu" then 0.5 else 0)
		U.picture(f, t.id, 8, 28, 52).ZIndex = 3
		local n = label(f, X.t(t.id), 18, 10, 3, cw - 20, 27, if state == "zu" then COL.soft else COL.text, BOLD)
		n.TextScaled, n.TextWrapped = true, false -- der Name steht in einer Zeile ueber dem Bild
		make("UITextSizeConstraint", n, { MaxTextSize = 23, MinTextSize = 11 })
		n.ZIndex = 3
		label(f, if state == "frei" then X.t("open") elseif t.cost == 0 then X.t("free") else X.num(t.cost) .. " $", 20, 66, 42, cw - 70, 26, if state == "frei" then COL.green elseif state == "bereit" then COL.money else COL.soft, BOLD).ZIndex = 3
		local function explain()
			local s2 = X.t(t.id) .. ": " .. X.t(t.id .. "_d") .. " "
			if state == "zu" then
				local miss = {}
				for _, a in t.after do
					if not st.tech[a] then
						table.insert(miss, X.t(a))
					end
				end
				s2 ..= X.t("needs", table.concat(miss, ", "))
			elseif state ~= "frei" then
				s2 ..= if t.kind == "buy" then X.t("then_buy") elseif t.kind == "build" then X.t("then_build", C.build[t.id].price) elseif t.kind == "up" then X.t("then_up") else X.t("then_now")
			end
			info.Text = s2
			go.Visible = state == "bereit" or state == "arm"
			go.Text = if state == "arm" then X.t("need_more", t.cost - st.money) elseif t.cost == 0 then X.t("unlock_free") else X.t("unlock_n", t.cost)
			go.TextSize = 20
			go.BackgroundColor3 = if state == "bereit" then hex("1f8a4c") else COL.card2
			for id, m in marks do
				m.Enabled = id == t.id
			end
		end
		marks[t.id] = make("UIStroke", f, { Color = COL.money, Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Enabled = false })
		f.Activated:Connect(function()
			Ton.play("klick")
			U.pick = t.id
			explain()
		end)
		if U.pick == t.id then
			explain()
		end
	end
end
function PAGES.station(body, st, w, h)
	local s = list(body, w, h)
	for i, p in C.PARTS do
		local done, now = st.part > i, st.part == i
		local f = round(frame(s, 0, (i - 1) * 96, w - 60, 88, if now then COL.card2 else COL.card))
		edge(f, if now then COL.violet else COL.line, 1.5, if done or now then 0 else 0.5)
		label(f, X.t("p_" .. p.id), 24, 18, 6, 260, 32, if done then COL.green else COL.text, BOLD)
		label(f, if done then X.t("done") elseif now then X.t("part_now") else "", 17, 18, 40, 240, 24, COL.soft)
		label(f, X.t("p_" .. p.id .. "_d"), 19, 290, 6, w - 370, 30, COL.text)
		local x = 290
		for _, m in C.MATS do
			if p.need[m.id] then
				local have = if done then p.need[m.id] elseif now then st.partDone[m.id] or 0 else 0
				label(f, X.t(m.id) .. " " .. X.num(have) .. "/" .. X.num(p.need[m.id]), 17, x, 38, 200, 24, if have >= p.need[m.id] - 0.01 then COL.green else COL.soft)
				local b = round(frame(f, x, 66, 170, 8, COL.bg), 4)
				round(frame(b, 0, 0, 170 * math.clamp(have / p.need[m.id], 0, 1), 8, COL.violet), 4)
				x += 200
			end
		end
	end
end
function PAGES.price(body, st, w, h)
	local s = list(body, w, h)
	local k = st.luck * (1 + (st.ups.preis or 0) * C.up.preis.step + (st.earth - 1) * C.NEXT_BONUS + (if st.part > 2 then C.BONUS.boden else 0) + (if st.part > 6 then C.BONUS.ring else 0))
	local col = (w - 72) / 3
	for i, m in C.MATS do
		local n = i - 1
		local f = round(frame(s, (n % 3) * (col + 12), (n // 3) * 64, col, 56, COL.card))
		round(frame(f, 12, 14, 28, 28, hex(m.color)), 8)
		label(f, X.t(m.id), 20, 52, 0, col - 170, 56, COL.text, BOLD)
		label(f, string.gsub(string.format("%.1f", m.price * k), "%.", if X.lang == "de" then "," else ".") .. " $/kg", 20, col - 130, 0, 118, 56, COL.money, BOLD, Enum.TextXAlignment.Right)
	end
end
function PAGES.set(body, st, w, h, net)
	local s = list(body, w, h)
	local rows = {
		{ X.t("s_lang"), function()
			X.lang = if X.lang == "de" then "en" else "de"
			U.onLanguage()
		end },
		{ X.t("s_music", X.t(if Ton.on then "on" else "off")), function()
			Ton.on = not Ton.on
		end },
		{ X.t("s_tune", X.t(if Ton.music then "on" else "off")), function()
			Ton.music = not Ton.music
		end },
		if U.touch then false else { X.t("s_controls", X.t(if U.controls then "on" else "off")), function()
			U.controls = not U.controls
			U.keysFor = nil
		end },
		if not st then false else { X.t("s_tutor"), function()
			U.close()
			U.onTutor()
		end },
		if not st then false else { X.t("s_story"), function()
			U.close()
			U.onStory()
		end },
		if not st then false else { X.t("s_lobby"), function()
			U.close()
			net:FireServer("lobby")
		end },
		if not st then false else { X.t("s_world"), function()
			net:FireServer("welt")
		end },
		if not st then false else { X.t(if U.sure then "s_sure" else "s_new"), function()
			if U.sure then
				U.sure = false
				net:FireServer("neu")
				U.close()
			else
				U.sure = true
			end
		end },
	}
	local half, n = (w - 60) / 2, 0
	for i, r in rows do
		if r then
			local last = i == #rows
			local b = button(s, r[1], (n % 2) * (half + 12), (n // 2) * 70, half, 60, if last and U.sure then hex("8c2f4a") elseif last then COL.card2 else COL.deep, function()
				r[2]()
				U.refresh(true)
			end)
			b.TextWrapped = true
			n += 1
		end
	end
end

function U.refresh(force, st)
	lastState = st or lastState
	if not win or not tab then
		return
	end
	local s = sig(lastState)
	if s == lastSig and not force then
		if lastState and win:FindFirstChild("Kopf") then
			win.Kopf.Geld.Text = X.num(lastState.money) .. " $"
		end
		return
	end
	if not force and U.pressed and os.clock() - U.pressed < 1 then
		if not U.waiting then
			U.waiting = true
			task.delay(0.2, function()
				U.waiting = false
				U.refresh()
			end)
		end
		return
	end
	U.open(tab, lastState, lastNet)
end
function U.forget() -- zurueck in der Lobby
	lastState, clockFrom = nil, nil
end
function U.open(which, st, net, part) -- part = Abschnitt auf der Upgrade-Seite
	if U.winCard or not net then -- immer nur ein Fenster
		return
	end
	U.sure = U.sure and which == "set"
	U.part = part
	local spot = nil
	if win then
		local sf = win:FindFirstChildWhichIsA("ScrollingFrame")
		spot = tab == which and sf and sf.CanvasPosition
		win:Destroy()
	end
	lastState, lastNet = st, net
	tab, U.tab = which, which
	lastSig = sig(st)
	local w, h = math.min(1240, U.w - 16), math.min(760, U.h - 8)
	win = round(make("Frame", gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), BackgroundColor3 = COL.bg, BackgroundTransparency = 0.03, BorderSizePixel = 0, ZIndex = 10, Active = true }), 18)
	edge(win, COL.violet, 2)
	local top = make("Frame", win, { Name = "Kopf", Size = UDim2.new(1, 0, 0, 60), BackgroundTransparency = 1 })
	local tabs = if st then TABS else LOBBY
	local tw = math.min(160, (w - 250) / #tabs)
	for i, t in tabs do
		local b = button(top, X.t("w_" .. t), 16 + (i - 1) * tw, 8, tw - 8, 50, if t == which then COL.violet else COL.card2, function()
			U.open(t, lastState, net)
		end)
		b.TextScaled = true
		make("UITextSizeConstraint", b, { MaxTextSize = 19, MinTextSize = 11 })
		make("UIPadding", b, { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) })
	end
	local m = label(top, if st then X.num(st.money) .. " $" else "", 24, 0, 12, 170, 42, COL.money, BOLD, Enum.TextXAlignment.Right)
	m.Name = "Geld"
	m.Position = UDim2.new(1, -246, 0, 12)
	local x = button(top, "X", 0, 0, 60, 50, hex("8c2f4a"), U.close)
	x.TextSize = 28
	x.Position = UDim2.new(1, -70, 0, 8)
	x.InputBegan:Connect(function(i) -- schon beim Druecken: wenn das Bild kurz stockt, ginge ein schneller Klick sonst verloren
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			U.close()
		end
	end)
	if which ~= "set" and which ~= "up" and which ~= "tree" then
		label(win, X.t(which .. "_sub"), 18, 24, 60, w - 48, 34, COL.soft)
	end
	PAGES[which](win, st, w, h, net)
	if spot and not part then
		local sf = win:FindFirstChildWhichIsA("ScrollingFrame")
		if sf then
			sf.CanvasPosition = spot
		end
	end
end

-- Auswahl fuer den Sortierer
function U.choose(now, run)
	if U.winCard then
		return
	end
	U.close()
	local w, h = math.min(1000, U.w - 24), math.min(520, U.h - 12)
	win = round(make("Frame", gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), BackgroundColor3 = COL.bg, BackgroundTransparency = 0.03, ZIndex = 10, Active = true }), 18)
	edge(win, COL.violet, 2)
	tab = nil
	label(win, X.t("sort_head"), 26, 24, 10, w - 100, 44, COL.text, BOLD)
	button(win, "X", w - 64, 12, 48, 42, COL.card2, U.close)
	local s = make("ScrollingFrame", win, { Position = UDim2.fromOffset(20, 66), Size = UDim2.fromOffset(w - 40, h - 82), BackgroundTransparency = 1, BorderSizePixel = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 8 })
	local col = (w - 72) / 4
	for i, m in C.MATS do
		local n = i - 1
		local b = button(s, X.t(m.id), (n % 4) * (col + 8), (n // 4) * 64, col, 56, if m.id == now then COL.violet else COL.card2, function()
			run(m.id)
			U.close()
		end)
		b.TextSize = 19
	end
end
function U.chooser()
	return win ~= nil and tab == nil
end

-- Erde geschafft
function U.win(st, net)
	if U.winCard or win or os.clock() < (U.winLater or 0) then -- erst wenn kein anderes Fenster offen ist
		return
	end
	local w, h = math.min(760, U.w - 24), 330
	local f = round(make("Frame", gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), BackgroundColor3 = COL.bg, BackgroundTransparency = 0.05, ZIndex = 20, Active = true }), 20)
	U.winCard = f
	edge(f, COL.money, 3)
	U.picture(f, "krone", 24, 60, 180)
	label(f, X.t("win"), 40, 220, 20, w - 310, 56, COL.money, BOLD)
	label(f, X.t("win_d", C.NEXT_BONUS * 100 * st.earth), 21, 220, 80, w - 240, 140, COL.text)
	button(f, X.t("next_earth"), 220, 246, w - 250, 56, COL.deep, function()
		net:FireServer("naechste")
	end)
	button(f, "X", w - 64, 12, 48, 42, COL.card2, function() -- spaeter: kommt nach einer Minute wieder
		U.winLater = os.clock() + 60
		U.winOff()
	end)
end
function U.winOff()
	if U.winCard then
		U.winCard:Destroy()
		U.winCard = nil
	end
end
return U
