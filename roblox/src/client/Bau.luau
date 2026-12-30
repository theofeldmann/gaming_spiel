--!nonstrict
-- Baumodus: Blick von oben auf die Fabrik. Baender ziehen, drehen, abreissen, aufwerten.
local RS = game:GetService("ReplicatedStorage")
local Input = game:GetService("UserInputService")
local C = require(RS.Shared.Config)
local F = require(RS.Shared.Factory)
local X = require(RS.Shared.Texts)
local Ton = require(script.Parent.Ton)
local B = require(script.Parent.Bild)
local U = require(script.Parent.Ui)
local M = { on = false, tool = "band", dir = 0 }
local net, state, bar, ghost, ghostKey, grid, arrow
local W, H = C.DECK.w * C.TILE, C.DECK.h * C.TILE
local focus, zoom = Vector3.new(C.DECK.x + 45, 0, 0), 74
local down, last = false, nil
local before -- Kamera vor dem Bauen
local green, red = Color3.fromHex("7df0ae"), Color3.fromHex("ff6b6b")

function M.setup(n, getState)
	net, state = n, getState
end
local function clearGhost()
	if ghost then
		ghost:Destroy()
		ghost, ghostKey = nil, nil
	end
end
local function price(id)
	local st = state()
	local k = 1
	if C.build[id].rate then
		for _, o in B.b do
			if o.id == id then
				k *= C.ROBOT_GROW
			end
		end
	end
	return math.round(C.build[id].price * k * (1 - (st.ups.rabatt or 0) * C.up.rabatt.step))
end
function M.bar()
	if bar then
		bar:Destroy()
		bar = nil
	end
	if not M.on then
		return
	end
	local st = state()
	local ids = {}
	for _, b in C.BUILD do
		if st.tech[b.tech] then
			table.insert(ids, b.id)
		end
	end
	table.insert(ids, "remove")
	table.insert(ids, "mk")
	local w = math.min(U.w - 24, #ids * 124 + 20)
	bar = U.round(U.make("Frame", U.gui, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(w, 176), BackgroundColor3 = U.COL.bg, BackgroundTransparency = 0.1, ZIndex = 5, Active = true }), 16)
	U.edge(bar, U.COL.violet, 1.5)
	M.info = U.label(bar, "", 19, 16, 128, w - (if U.touch then 330 else 32), 42, U.COL.text)
	local s = U.make("ScrollingFrame", bar, { Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(w - 20, 120), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(#ids * 104, 0), ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.X })
	for i, id in ids do
		local on = M.tool == id
		local f = U.round(U.make("TextButton", s, { Position = UDim2.fromOffset((i - 1) * 124, 0), Size = UDim2.fromOffset(118, 112), Text = "", BackgroundColor3 = if on then U.COL.deep else U.COL.card, BorderSizePixel = 0 }), 10)
		U.edge(f, if on then U.COL.violet else U.COL.line, if on then 3 else 1)
		if C.build[id] then
			U.picture(f, id, 28, 2, 62)
		else
			U.make("TextLabel", f, { Position = UDim2.fromOffset(26, 6), Size = UDim2.fromOffset(66, 58), BackgroundTransparency = 1, Text = if id == "mk" then "⭐" else "🗑", TextSize = 42 })
		end
		local n = U.label(f, if C.build[id] then X.t(id) else X.t("b_" .. id), 17, 2, 63, 114, 25, U.COL.text, Enum.Font.BuilderSansBold, Enum.TextXAlignment.Center)
		n.TextScaled = true
		U.make("UITextSizeConstraint", n, { MaxTextSize = 17, MinTextSize = 13 })
		U.label(f, if C.build[id] then X.num(price(id)) .. " $" else (if id == "mk" then "V" else "X"), 18, 3, 87, 112, 22, U.COL.money, Enum.Font.BuilderSansBold, Enum.TextXAlignment.Center)
		f.Activated:Connect(function()
			Ton.play("klick")
			M.pick(id)
		end)
	end
	if U.touch then
		U.button(bar, X.t("b_turn"), w - 300, 130, 140, 40, U.COL.deep, function()
			M.rotate()
		end)
		U.button(bar, X.t("b_done"), w - 152, 130, 140, 40, U.COL.violet, function()
			M.toggle(false)
		end)
	end
	M.explain()
end
function M.explain()
	if not M.info then
		return
	end
	local st = state()
	local power = "  ·  " .. X.t("power_n", st.demand, st.supply)
	M.info.Text = (if C.build[M.tool] then X.t(M.tool) .. ": " .. X.t(M.tool .. "_d") elseif M.tool == "mk" then X.t("c_mk") else X.t("c_remove")) .. power
	M.info.TextColor3 = if st.demand > st.supply then U.COL.red else U.COL.text
end
function M.pick(id)
	M.tool = id
	clearGhost()
	M.bar()
end
function M.rotate()
	M.dir = (M.dir + 1) % 4
	local t = M.at
	if t and B.b[t] and C.build[M.tool] then
		net:FireServer("drehen", t, (B.b[t].dir + 1) % 4)
	end
	clearGhost()
end
function M.toggle(v)
	if v == M.on then
		return
	end
	M.on = v
	down = false
	U.close()
	local cam = workspace.CurrentCamera
	if v then
		if not state().tech[C.build[M.tool] and C.build[M.tool].tech or "band"] then
			M.tool = "band"
		end
		before = cam.CFrame
		cam.CameraType = Enum.CameraType.Scriptable
		if not grid then
			grid = Instance.new("Folder")
			for i = 0, C.DECK.w do
				B.part(Vector3.new(0.12, 0.05, H), CFrame.new(C.DECK.x + i * C.TILE, C.DECK_Y + 0.03, 0), Color3.fromHex("8a78d8"), Enum.Material.Neon, grid).Transparency = 0.55
			end
			for i = 0, C.DECK.h do
				B.part(Vector3.new(W, 0.05, 0.12), CFrame.new(C.DECK.x + W / 2, C.DECK_Y + 0.03, i * C.TILE - H / 2), Color3.fromHex("8a78d8"), Enum.Material.Neon, grid).Transparency = 0.55
			end
			arrow = Instance.new("Model")
			B.part(Vector3.new(0.7, 0.3, 3), CFrame.new(0, 9, 3.4), green, Enum.Material.Neon, arrow)
			B.part(Vector3.new(0.7, 0.3, 2), CFrame.new(0.6, 9, 4.3) * CFrame.Angles(0, -0.8, 0), green, Enum.Material.Neon, arrow)
			B.part(Vector3.new(0.7, 0.3, 2), CFrame.new(-0.6, 9, 4.3) * CFrame.Angles(0, 0.8, 0), green, Enum.Material.Neon, arrow)
			arrow.WorldPivot = CFrame.new()
		end
		grid.Parent = B.fMisc
	else
		if before then
			cam.CFrame = before
		end
		cam.CameraType = Enum.CameraType.Custom
		grid.Parent = nil
		arrow.Parent = nil
		clearGhost()
	end
	M.bar()
	M.onToggle(v)
end

local function tileUnder(pos)
	local cam = workspace.CurrentCamera
	local r = cam:ViewportPointToRay(pos.X, pos.Y)
	if math.abs(r.Direction.Y) < 0.001 then
		return nil
	end
	local k = (C.DECK_Y - r.Origin.Y) / r.Direction.Y
	return if k > 0 then B.tileAt(r.Origin + r.Direction * k) else nil
end
local function use(t, drag)
	if not t then
		return
	end
	if M.tool == "remove" then
		if B.b[t] then
			net:FireServer("abreissen", t)
			Ton.play("weg")
		end
	elseif M.tool == "mk" then
		if not drag and B.b[t] then
			net:FireServer("aufwerten", t)
		end
	else
		if drag and M.tool ~= "band" then
			return
		end
		if drag and last then
			for d = 0, 3 do
				if F.step(last, d) == t then
					M.dir = d
					local o = B.b[last]
					if not o or o.id == "band" then
						net:FireServer("drehen", last, d)
					end
				end
			end
		end
		local o = B.b[t]
		if not o then
			net:FireServer("bauen", t, M.tool, M.dir)
		elseif o.id == "band" and M.tool ~= "band" then -- Maschine ersetzt das Band und behaelt seine Richtung
			net:FireServer("bauen", t, M.tool, o.dir)
		end
	end
end
function M.press(pos)
	down = true
	last = tileUnder(pos)
	use(last, false)
end
function M.release()
	down, last = false, nil
end
function M.pan(v)
	focus += Vector3.new(v.Y, 0, -v.X) * zoom * 0.0025
end
function M.wheel(v)
	zoom = math.clamp(zoom - v * 9, 28, 150)
end
function M.step(dt, pos)
	if not M.on then
		return
	end
	local mv = Vector3.zero
	if not Input:GetFocusedTextBox() then
		for key, d in { W = Vector3.xAxis, S = -Vector3.xAxis, A = -Vector3.zAxis, D = Vector3.zAxis, Up = Vector3.xAxis, Down = -Vector3.xAxis, Left = -Vector3.zAxis, Right = Vector3.zAxis } do
			if Input:IsKeyDown(Enum.KeyCode[key]) then
				mv += d
			end
		end
	end
	focus += mv * dt * zoom * 1.1
	focus = Vector3.new(math.clamp(focus.X, C.DECK.x, C.DECK.x + W), 0, math.clamp(focus.Z, -H / 2, H / 2))
	local cam = workspace.CurrentCamera
	-- von der Grube her gesehen: oben auf dem Bildschirm ist +X
	local want = CFrame.lookAt(focus + Vector3.new(-zoom * 0.55, zoom, 0), focus)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = cam.CFrame:Lerp(want, 1 - math.exp(-12 * dt))
	local t = tileUnder(pos)
	M.at = t
	if down and t and t ~= last then
		use(t, true)
		last = t
	end
	-- Vorschau
	if t and C.build[M.tool] and not B.b[t] then
		local key = M.tool .. M.dir
		if key ~= ghostKey then
			clearGhost()
			ghost, ghostKey = B.make(M.tool, M.dir, 1), key
			for _, p in ghost:GetDescendants() do
				if p:IsA("BasePart") then
					p.Transparency = 0.45
				end
			end
			ghost.Parent = B.fMisc
		end
		local ok = state().money >= price(M.tool)
		ghost:PivotTo(CFrame.new(B.tilePos(t)) * B.turn(M.dir))
		arrow:PivotTo(CFrame.new(B.tilePos(t)) * B.turn(M.dir))
		for _, p in arrow:GetChildren() do
			p.Color = if ok then green else red
		end
		arrow.Parent = B.fMisc
	else
		clearGhost()
		if t and B.b[t] then
			arrow:PivotTo(CFrame.new(B.tilePos(t)) * B.turn(B.b[t].dir))
			for _, p in arrow:GetChildren() do
				p.Color = if M.tool == "remove" then red else green
			end
			arrow.Parent = B.fMisc
		else
			arrow.Parent = nil
		end
	end
end
return M
