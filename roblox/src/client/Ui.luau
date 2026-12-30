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
local Run = game:GetService("RunService")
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
U.touch = Input.TouchEnabled and not Input.KeyboardEnabled

local function make(class, parent, props)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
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

function U.fit()
	local v = workspace.CurrentCamera.ViewportSize
	U.k = math.clamp(math.min(v.Y / 860, v.X / 1500), 0.48, 1.5)
	scale.Scale = U.k
	-- nicht aus der Fensterhoehe rechnen: Roblox zieht oben seine eigene Leiste ab, und die steht erst spaeter fest
	local free = holder.AbsoluteSize
	if free.Y < 10 then
		free = v
	end
	U.w, U.h = free.X / U.k, free.Y / U.k
	screen.Size = UDim2.fromOffset(U.w, U.h)
end
U.fit()
holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(U.fit)

-- ---------- Bildchen aus den 3D-Modellen ----------
local PIC = {
	spaten = "spaten", spitzhacke = "spitzhacke", boeller = "boeller", nachschub = "boeller", hammer = "hammer", bohrer = "bohrer", karre = "karre", rakete = "rucksack", minibagger = "minibagger", bagger = "bagger", schaufelrad = "schaufelrad", roboter1 = "roboter", roboter2 = "roboter2", roboter3 = "roboter2", mini_fahr = "mini_fahr", mini_flug = "mini_flug", besen = "besen",
}
local SIGN = { sack = "🎒", stiefel = "🥾", mk2 = "⭐", mk3 = "🌟", u_graben = "💪", u_tragen = "🦵", u_handel = "🤝", u_fabrik = "🔧", kraft = "💪", arm = "📏", tempo = "⏱", breite = "↔", platz = "🎒", beine = "🦵", preis = "🤝", rabatt = "🏷", bandtempo = "⏩", maschinen = "⚙", roboter = "🤖", schub = "🔥" }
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
-- Knoepfe links: Name, Zeichen, Text, Taste
local MENU = { { "up", "💪", "b_up", "U" }, { "tree", "🌳", "b_tree", "K" }, { "build", "🔨", "b_build", "B" }, { "bonus", "🎁", "b_bonus" }, { "home", "🏠", "b_home", "Q" }, { "set", "⚙️", "b_set" } }
local function big(id, icon, text, x, y, w, h, color, run)
	local b = button(H.menu, "", x, y, w, h, color, run)
	edge(b, if id == "shop" then COL.money else COL.line, if id == "shop" then 2.5 else 1.5)
	label(b, icon, 28, 10, 0, 40, h)
	local l = label(b, text, 21, 50, 0, w - 58, h, if id == "shop" then hex("3a2500") else COL.text, BOLD)
	l.TextScaled = true
	make("UITextSizeConstraint", l, { MaxTextSize = if id == "shop" then 28 else 21, MinTextSize = 12 })
	return b
end
function U.menu(st, car)
	local ready = U.bonus.tag.ready
	local key = X.lang .. tostring(st ~= nil) .. tostring(car) .. tostring(ready) .. (if st then st.booms .. tostring(st.tech.band) else "")
	if key == U.menuFor or not H.menu then
		return
	end
	U.menuFor = key
	H.menu:ClearAllChildren()
	big("shop", "🛒", X.t("b_shop") .. "  " .. ROBUX, 0, 0, 300, 64, COL.money, function()
		U.run.robux()
	end)
	local n = 0
	for _, e in MENU do
		if st or e[1] == "bonus" or e[1] == "set" then
			local b = big(e[1], e[2], X.t(e[3]) .. (if e[4] and not U.touch then " (" .. e[4] .. ")" else ""), (n % 2) * 154, 74 + (n // 2) * 64, 146, 56, COL.card2, function()
				U.run[e[1]]()
			end)
			if e[1] == "build" and not st.tech.band then
				b.BackgroundTransparency = 0.5
			end
			if e[1] == "bonus" and ready then -- gruener Punkt: Es liegt etwas bereit
				b.BackgroundColor3 = COL.deep
				round(frame(b, 124, 6, 16, 16, COL.green), 8)
			end
			n += 1
		end
	end
	local y = 74 + math.ceil(n / 2) * 64
	if car then
		big("leave", "🚪", X.t("c_leave") .. (if U.touch then "" else " (F)"), 0, y, 300, 56, COL.deep, function()
			U.run.leave()
		end)
	elseif st and st.booms > 0 then
		big("boom", "🧨", X.t("b_boom_n", st.booms) .. (if U.touch then "" else " (G)"), 0, y, 300, 56, COL.card2, function()
			U.run.boom()
		end)
	end
end
function U.buildHud()
	hud:ClearAllChildren()
	H = {}
	-- links: Geld, Ladung, Ziel, darunter die Knoepfe
	local a = card(16, 10, 300, 118)
	H.moneyCard = a
	H.money = label(a, "", 40, 16, 4, 270, 46, COL.money, BOLD)
	H.income = label(a, "", 18, 16, 44, 270, 20, COL.soft)
	H.carry = label(a, "", 18, 16, 66, 270, 22, COL.text)
	local bar = round(frame(a, 16, 92, 268, 14, COL.card2), 7)
	H.bar = round(frame(bar, 0, 0, 0, 14, COL.violet), 7)
	H.goalCard = card(16, 136, 300, 100)
	label(H.goalCard, X.t("goal"), 18, 16, 4, 260, 22, COL.violet, BOLD)
	H.goal = label(H.goalCard, "", 19, 16, 26, 272, 70, COL.text)
	H.menu = make("Frame", hud, { Position = UDim2.fromOffset(16, if U.inLobby then 10 else 246), Size = UDim2.fromOffset(300, 330), BackgroundTransparency = 1 })
	U.menuFor = nil
	-- oben Mitte: Prozentzahl und Zeit
	local p = card(0, 10, 380, 118)
	p.AnchorPoint, p.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 10)
	H.top = p
	label(p, X.t("left"), 18, 0, 4, 380, 22, COL.soft, BOLD, Enum.TextXAlignment.Center)
	H.percent = label(p, "", 42, 0, 24, 380, 44, COL.text, BOLD, Enum.TextXAlignment.Center)
	local pb = round(frame(p, 24, 72, 332, 10, COL.card2), 5)
	H.pbar = round(frame(pb, 0, 0, 332, 10, COL.violet), 5)
	H.time = label(p, "", 20, 0, 86, 380, 28, COL.soft, BOLD, Enum.TextXAlignment.Center)
	if U.inLobby then
		p.Size = UDim2.fromOffset(620, 92)
		p:ClearAllChildren()
		round(p, 14)
		edge(p, COL.violet, 2)
		label(p, X.t("lobby_head"), 34, 0, 8, 620, 42, COL.money, BOLD, Enum.TextXAlignment.Center)
		label(p, X.t("lobby_d"), 21, 0, 50, 620, 30, COL.text, nil, Enum.TextXAlignment.Center)
	end
	a.Visible, H.goalCard.Visible = not U.inLobby, not U.inLobby
	-- rechts: Bestellung, darunter auf Wunsch die Tastenliste
	H.orderCard = card(0, 10, 300, 62)
	H.orderCard.AnchorPoint, H.orderCard.Position = Vector2.new(1, 0), UDim2.new(1, -16, 0, 10)
	label(H.orderCard, X.t("order"), 18, 16, 5, 270, 22, COL.money, BOLD)
	H.order = label(H.orderCard, "", 19, 16, 28, 270, 26, COL.text)
	H.orderCard.Visible = false
	H.keys = card(0, 10, 300, 40)
	H.keys.AnchorPoint, H.keys.Position = Vector2.new(1, 0), UDim2.new(1, -16, 0, 82)
	H.keys.Visible = false
	-- Tank vom Jetpack, nur in der Luft zu sehen
	H.fuel = card(0, 0, 260, 34)
	H.fuel.AnchorPoint, H.fuel.Position, H.fuel.Visible = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -30), false
	label(H.fuel, "🔥", 20, 8, 0, 30, 34)
	H.fuelBar = round(frame(H.fuel, 42, 11, 206, 12, COL.money), 6)
	U.toasts = make("Frame", hud, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 138), Size = UDim2.fromOffset(620, 200), BackgroundTransparency = 1 })
	make("UIListLayout", U.toasts, { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center })
	U.keysFor = nil
	if U.inLobby then
		U.menu(nil, nil)
	end
end
function U.fuel(k)
	H.fuel.Visible = k < 1
	H.fuelBar.Size = UDim2.fromOffset(206 * math.clamp(k, 0, 1), 12)
end
-- Die Uhr laeuft beim Spieler weiter, der Server gibt immer wieder die richtige Zeit vor
local clockAt, clockFrom, tClock = 0, nil, 0
function U.step(dt)
	tClock += dt
	if tClock < 0.25 or not clockFrom or U.inLobby or not H.time then
		return
	end
	tClock = 0
	local st = clockFrom
	local s = "⏱ " .. X.time(st.finish or (st.time + os.clock() - clockAt)) .. "  ·  " .. X.t(st.diff)
	if st.boost > 0 then
		s ..= "  ·  2× " .. X.time(math.max(0, st.boost - (os.clock() - clockAt)))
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

local shownMoney = 0
function U.state(st, car)
	clockAt, clockFrom = os.clock(), st
	U.menu(st, car)
	H.percent.Text = X.percent(st.share)
	Tween:Create(H.pbar, TweenInfo.new(0.4), { Size = UDim2.fromOffset(332 * st.share, 10) }):Play()
	if math.abs(st.money - shownMoney) > 0.5 then
		shownMoney = st.money
	end
	H.money.Text = X.num(st.money) .. " $"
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
	H.goal.Text = U.goal(st)
end
function U.load(carry, room)
	local n = 0
	for _, v in carry do
		n += v
	end
	H.carry.Text = X.t("carry") .. ": " .. X.t("kg", X.num(n), X.num(room))
	Tween:Create(H.bar, TweenInfo.new(0.15), { Size = UDim2.fromOffset(268 * math.clamp(n / room, 0, 1), 14), BackgroundColor3 = if n >= room - 0.1 then COL.money else COL.violet }):Play()
	U.carried = n
	U.full = n >= room - 0.1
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
local PATH = { "spaten", "karre", "mini_fahr", "spitzhacke", "stiefel", "rakete", "band", "trenner", "roboter1", "hammer", "ofen", "minibagger", "roboter2", "bohrer", "walzwerk", "schmiede", "roboter3", "bagger", "mk2", "schaufelrad", "mk3" }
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
	local off = 1
	for _, id in { "sack", table.unpack(PATH) } do
		local t, s = C.tech[id], C.shop[id]
		if not st.tech[id] then
			return if st.money >= t.cost then X.t("g_tech", id) else X.t("g_save", id, st.money, t.cost)
		elseif s and not s.again and (st.own[id] or 0) < 1 then
			local price = math.round(s.price * (1 - (st.ups.rabatt or 0) * C.up.rabatt.step))
			return if st.money >= price then X.t("g_buy", id) else X.t("g_save", id, st.money, price)
		end
	end
	local p, m = missing(st)
	if p then
		return X.t("g_part", X.t("p_" .. p.id), needText(m, 2))
	end
	return X.t("g_rest")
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
	local l = round(make("TextLabel", U.toasts, { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 40), BackgroundColor3 = COL.bg, BackgroundTransparency = 0.12, Text = text, TextSize = 21, Font = BOLD, TextColor3 = color or COL.text }), 12)
	make("UIPadding", l, { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) })
	edge(l, color or COL.violet, 1.5, 0.3)
	local all = 0
	for _, c in U.toasts:GetChildren() do
		if c:IsA("TextLabel") then
			all += 1
		end
	end
	if all > 4 then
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
local TABS = { "robux", "bonus", "dinge", "maschinen", "up", "tree", "station", "price", "set" }
local LOBBY = { "robux", "bonus", "set" }
local lastState, lastNet
function U.isOpen()
	return win ~= nil
end
function U.close()
	if win then
		win:Destroy()
		win, tab, lastSig = nil, nil, nil
	end
end
local function machine(e) -- was im Maschinen-Laden steht
	return e.robot or C.CAR[e.id] ~= nil
end
-- Wo es das Naechste zu kaufen gibt
function U.shopTab(st)
	local own = setmetatable({ own = st.own, ups = st.ups, tech = st.tech, money = st.money }, G)
	for _, e in C.SHOP do
		if not machine(e) and not e.again and own:canBuy(e.id) and st.money >= U.priceOf("shop", e, st) then
			return "dinge"
		end
	end
	for _, e in C.SHOP do
		if machine(e) and own:canBuy(e.id) and st.money >= U.priceOf("shop", e, st) then
			return "maschinen"
		end
	end
	return "dinge"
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
	elseif tab == "dinge" or tab == "maschinen" or tab == "up" then
		local shop = tab ~= "up"
		if tab == "maschinen" then
			for _, b in C.BUILD do
				s ..= (if st.tech[b.tech] then "f" else "z") .. (if st.money >= b.price then "b" else "a")
			end
		end
		for _, e in if shop then C.SHOP else C.UPS do
			local lvl = if shop then st.own[e.id] or 0 else st.ups[e.id] or 0
			s ..= lvl .. (if st.money >= U.priceOf(if shop then "shop" else "up", e, st) then "b" else "a") .. (if st.tech[e.after or e.tech or e.id] then "f" else "z")
		end
		s ..= (st.ups.rabatt or 0) .. st.booms
	elseif tab == "station" then
		s ..= st.part
		for m, v in st.partDone do
			n += v
		end
		s ..= math.floor(n)
	elseif tab == "price" then
		s ..= (st.ups.preis or 0) .. st.earth .. st.part
	end
	return s .. tab .. X.lang .. tostring(Ton.on) .. tostring(Ton.music) .. tostring(U.controls) .. tostring(U.sure) .. tostring(U.figur)
end
function U.priceOf(kind, e, st)
	local off = 1 - (st.ups.rabatt or 0) * C.up.rabatt.step
	if kind == "shop" then
		return math.round(e.price * off * (if e.max then 1.5 ^ (st.own[e.id] or 0) else 1))
	end
	return math.round(e.cost * e.grow ^ (st.ups[e.id] or 0) * off)
end

local PAGES = {}
local function list(parent, w, h)
	local s = make("ScrollingFrame", parent, { Position = UDim2.fromOffset(20, 104), Size = UDim2.fromOffset(w - 40, h - 124), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 8, ScrollBarImageColor3 = COL.violet })
	return s
end
-- Was in einem Geschenk steckt, als Text
function U.gift(e, st)
	local out = {}
	if e.pts then
		table.insert(out, if st then "+" .. X.num(G.pack(st, e.pts)) .. " $" else X.t("g_pts", e.pts))
	end
	if e.boost then
		table.insert(out, X.t("g_boost", e.boost))
	end
	if e.boom then
		table.insert(out, X.t("g_boom", e.boom))
	end
	return table.concat(out, ", ")
end
local function goods(kind)
	return function(body, st, w, h, net)
		local s = list(body, w, h)
		local n, half = 0, (w - 72) / 2
		local function box(id, name, text, pay, ready, run)
			local f = round(frame(s, (n % 2) * (half + 12), (n // 2) * 122, half, 112, COL.card))
			edge(f, if ready then COL.violet else COL.line, 1.5)
			U.picture(f, id, 8, 8, 96)
			label(f, name, 24, 112, 6, half - 130, 30, COL.text, BOLD)
			label(f, text, 17, 112, 36, half - 128, 40, COL.soft)
			local b = button(f, pay, 112, 76, math.min(250, half - 130), 30, if ready then COL.deep else COL.card2, run)
			b.TextSize = 19
			n += 1
		end
		local later = {}
		for _, e in C.SHOP do
			if machine(e) == (kind == "maschinen") then
				local own = st.own[e.id] or 0
				if not st.tech[e.after or e.id] then
					if not e.again then
						table.insert(later, e)
					end
				elseif not e.again and own >= (e.max or 1) then -- bleibt an seinem Platz, damit beim Kaufen nichts verrutscht
					box(e.id, X.t(e.id) .. (if own > 1 then "  ×" .. own else ""), X.t(e.id .. "_d"), "✔ " .. X.t("robux_owned"), false, function() end)
				elseif not e.again or (st.own[e.after] or 0) > 0 then
					local price = U.priceOf("shop", e, st)
					box(e.id, X.t(e.id) .. (if own > 0 then "  ×" .. own else ""), X.t(e.id .. "_d"), if st.money >= price then X.num(price) .. " $" else X.t("need_more", price - st.money), st.money >= price, function()
						net:FireServer("kaufen", e.id)
					end)
				end
			end
		end
		if kind == "maschinen" then
			for _, b in C.BUILD do
				if st.tech[b.tech] then
					local price = math.round(b.price * (1 - (st.ups.rabatt or 0) * C.up.rabatt.step))
					box(b.id, X.t(b.id), X.t(b.id .. "_d"), X.t("place_it", X.num(price)), st.money >= price, function()
						U.run.place(b.id)
					end)
				end
			end
		end
		for i, e in later do -- worauf man sich freuen kann
			if i <= 4 then
				box(e.id, X.t(e.id), X.t(e.id .. "_d"), "🔒 " .. X.t("locked"), false, function()
					U.open("tree", lastState, net)
				end)
			end
		end
		if n == 0 then
			label(s, X.t("shop_empty"), 22, 0, 20, w - 60, 60, COL.soft)
		end
	end
end
PAGES.dinge, PAGES.maschinen = goods("dinge"), goods("maschinen")
function PAGES.robux(body, st, w, h, net)
	local s = list(body, w, h)
	local col, n = (w - 76) / 3, 0
	for _, e in C.ROBUX do
		if e.nr > 0 or U.bonus.studio then
			local own = U.bonus.pass[e.id]
			local f = round(frame(s, (n % 3) * (col + 12), (n // 3) * 214, col, 202, COL.card), 16)
			edge(f, if e.pass then COL.money else COL.violet, 2)
			label(f, e.icon, 62, 14, 10, 84, 84, nil, nil, Enum.TextXAlignment.Center)
			local t = label(f, X.t(e.id), 26, 108, 12, col - 122, 60, COL.text, BOLD)
			t.TextScaled = true
			make("UITextSizeConstraint", t, { MaxTextSize = 26, MinTextSize = 16 })
			label(f, if e.pts then (if st then X.t("k_geld_d", G.pack(st, e.pts)) else X.t("k_geld_l")) else X.t(e.id .. "_d"), 19, 18, 88, col - 36, 54, COL.soft)
			local b = button(f, if own then X.t("robux_owned") elseif e.nr == 0 then X.t("robux_test") .. "  ·  " .. ROBUX .. e.robux else ROBUX .. " " .. e.robux, 18, 148, col - 36, 42, if own then COL.card2 else hex("1f8a4c"), function()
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
			b.TextSize = 23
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
function PAGES.up(body, st, w, h, net)
	local s = list(body, w, h)
	local n, half = 0, (w - 72) / 2
	for _, e in C.UPS do
		if st.tech[e.tech] and (e.figur or not U.figur) then
			local lvl, price = st.ups[e.id] or 0, U.priceOf("up", e, st)
			local full = lvl >= e.max
			local f = round(frame(s, (n % 2) * (half + 12), (n // 2) * 122, half, 112, COL.card))
			edge(f, if not full and st.money >= price then COL.violet else COL.line, 1.5)
			U.picture(f, e.id, 8, 8, 96)
			label(f, X.t(e.id), 24, 112, 6, half - 130, 30, COL.text, BOLD)
			label(f, X.t(e.id .. "_d") .. " · " .. X.t("level", lvl, e.max), 17, 112, 36, half - 128, 38, COL.soft)
			local b = button(f, if full then X.t("maxed") elseif st.money >= price then X.num(price) .. " $" else X.t("need_more", price - st.money), 112, 76, math.min(230, half - 130), 30, if not full and st.money >= price then COL.deep else COL.card2, function()
				if not full then
					net:FireServer("upgrade", e.id)
				end
			end)
			b.TextSize = 19
			n += 1
		end
	end
	if n == 0 then
		label(s, X.t("up_empty"), 22, 0, 20, w - 60, 60, COL.soft)
	end
end
local treeAt = Vector2.zero
function PAGES.tree(body, st, w, h, net)
	local ch, gx, gy, left = 84, 14, 16, 96
	local cw = math.clamp(math.floor((w - 40 - left) / 7 - gx), 158, 190) -- alle sieben Spalten passen nebeneinander
	local s = make("ScrollingFrame", body, { Position = UDim2.fromOffset(14, 100), Size = UDim2.fromOffset(w - 28, h - 188), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(left + 7 * (cw + gx), 6 * (ch + gy)), ScrollBarThickness = 8, ScrollBarImageColor3 = COL.violet, ScrollingDirection = Enum.ScrollingDirection.XY, CanvasPosition = treeAt })
	s:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		treeAt = s.CanvasPosition
	end)
	local info = label(body, "", 20, 26, h - 82, w - 52, 66, COL.soft)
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
		U.picture(f, t.id, 4, 12, 60).ZIndex = 3
		local n = label(f, X.t(t.id), 18, 66, 6, cw - 70, 48, if state == "zu" then COL.soft else COL.text, BOLD)
		n.TextScaled = true
		make("UITextSizeConstraint", n, { MaxTextSize = 19, MinTextSize = 13 })
		n.ZIndex = 3
		label(f, if state == "frei" then X.t("open") elseif t.cost == 0 then X.t("free") else X.num(t.cost) .. " $", 18, 66, 54, cw - 70, 24, if state == "frei" then COL.green elseif state == "bereit" then COL.money else COL.soft, BOLD).ZIndex = 3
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
				s2 ..= if t.kind == "buy" then X.t("then_buy", C.shop[t.id].price) elseif t.kind == "build" then X.t("then_build", C.build[t.id].price) elseif t.kind == "up" then X.t("then_up") else X.t("then_now")
			end
			info.Text = s2
		end
		f.MouseEnter:Connect(explain)
		f.SelectionGained:Connect(explain)
		f.Activated:Connect(function()
			explain()
			if state == "bereit" then
				net:FireServer("skill", t.id)
			else
				Ton.play("nein")
			end
		end)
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
		{ X.t("s_controls", X.t(if U.controls then "on" else "off")), function()
			U.controls = not U.controls
			U.keysFor = nil
		end },
		{ X.t("s_story"), function()
			U.close()
			U.onStory()
		end },
		{ X.t("s_lobby"), function()
			U.close()
			net:FireServer("lobby")
		end },
		{ X.t("s_world"), function()
			net:FireServer("welt")
		end },
		{ X.t(if U.sure then "s_sure" else "s_new"), function()
			if U.sure then
				U.sure = false
				net:FireServer("neu")
				U.close()
			else
				U.sure = true
			end
		end },
	}
	for i, r in rows do
		if not st and i > 4 then -- in der Lobby gibt es nichts zu wechseln
			break
		end
		button(s, r[1], 0, (i - 1) * 66, math.min(620, w - 60), 56, if i == 8 and U.sure then hex("8c2f4a") elseif i == 8 then COL.card2 else COL.deep, function()
			r[2]()
			U.refresh(true)
		end)
	end
end

function U.refresh(force, st)
	lastState = st or lastState
	if not win or not tab then
		return
	end
	local s = sig(lastState)
	if s == lastSig and not force then
		if lastState then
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
function U.open(which, st, net, figur)
	if U.winCard or not net then -- immer nur ein Fenster
		return
	end
	U.sure = U.sure and which == "set"
	if figur ~= nil or which ~= "up" then
		U.figur = figur == true
	end
	local spot = nil
	if win then
		local sf = win:FindFirstChildWhichIsA("ScrollingFrame")
		spot = tab == which and sf and sf.CanvasPosition
		win:Destroy()
	end
	lastState, lastNet = st, net
	tab, U.tab = which, which
	lastSig = sig(st)
	local w, h = math.min(1500, U.w - 24), math.min(800, U.h - 12)
	win = round(make("Frame", gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), BackgroundColor3 = COL.bg, BackgroundTransparency = 0.03, BorderSizePixel = 0, ZIndex = 10, Active = true }), 18)
	edge(win, COL.violet, 2)
	local top = make("Frame", win, { Name = "Kopf", Size = UDim2.new(1, 0, 0, 60), BackgroundTransparency = 1 })
	local tabs = if st then TABS else LOBBY
	local tw = math.min(172, (w - 260) / #tabs)
	for i, t in tabs do
		local b = button(top, X.t("w_" .. t), 16 + (i - 1) * tw, 12, tw - 8, 42, if t == which then COL.violet else COL.card2, function()
			U.open(t, lastState, net, false)
		end)
		b.TextSize = if tw < 150 then 16 else 19
	end
	local m = label(top, if st then X.num(st.money) .. " $" else "", 24, 0, 12, 170, 42, COL.money, BOLD, Enum.TextXAlignment.Right)
	m.Name = "Geld"
	m.Position = UDim2.new(1, -242, 0, 12)
	local x = button(top, "X", 0, 0, 48, 42, COL.card2, U.close)
	x.Position = UDim2.new(1, -64, 0, 12)
	x.InputBegan:Connect(function(i) -- schon beim Druecken: wenn das Bild kurz stockt, ginge ein schneller Klick sonst verloren
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			U.close()
		end
	end)
	label(win, if which == "set" then "" else X.t((if which == "up" and U.figur then "figur" else which) .. "_sub"), 18, 24, 62, w - 48, 34, COL.soft)
	PAGES[which](win, st, w, h, net)
	if spot then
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
