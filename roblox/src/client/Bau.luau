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
	local w = math.min(U.w - 20, math.max(760, #ids * 108 + 20))
	bar = U.round(U.make("Frame", U.gui, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.fromOffset(w, 168), BackgroundColor3 = U.COL.bg, BackgroundTransparency = 0.08, ZIndex = 5, Active = true }), 16)
	U.edge(bar, U.COL.violet, 1.5)
	M.info = U.label(bar, "", 19, 14, 108, w - 330, 56, U.COL.text)
	M.info.TextScaled = true
	U.make("UITextSizeConstraint", M.info, { MaxTextSize = 19, MinTextSize = 13 })
	local s = U.make("ScrollingFrame", bar, { Position = UDim2.fromOffset(10, 6), Size = UDim2.fromOffset(w - 20, 104), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(#ids * 108, 0), ScrollBarThickness = 5, ScrollingDirection = Enum.ScrollingDirection.X, CanvasPosition = M.scroll or Vector2.zero })
	s:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		M.scroll = s.CanvasPosition
	end)
	for i, id in ids do
		local on = M.tool == id
		local f = U.round(U.make("TextButton", s, { Position = UDim2.fromOffset((i - 1) * 108, 0), Size = UDim2.fromOffset(102, 96), Text = "", BackgroundColor3 = if on then U.COL.deep else U.COL.card, BorderSizePixel = 0 }), 10)
		U.edge(f, if on then U.COL.violet else U.COL.line, if on then 3 else 1)
		if C.build[id] then
			U.picture(f, id, 24, 1, 54)
		else
			U.make("TextLabel", f, { Position = UDim2.fromOffset(20, 4), Size = UDim2.fromOffset(62, 50), BackgroundTransparency = 1, Text = if id == "mk" then "⭐" else "🗑", TextSize = 42 })
		end
		local n = U.label(f, if C.build[id] then X.t(id) else X.t("b_" .. id), 17, 2, 53, 98, 22, U.COL.text, Enum.Font.BuilderSansBold, Enum.TextXAlignment.Center)
		n.TextScaled = true
		U.make("UITextSizeConstraint", n, { MaxTextSize = 17, MinTextSize = 13 })
		U.label(f, if id == "band" then X.t("per_meter", math.max(1, math.round(price(id) / C.METER))) elseif C.build[id] then X.num(price(id)) .. " $" else "", 16, 1, 74, 100, 20, U.COL.money, Enum.Font.BuilderSansBold, Enum.TextXAlignment.Center)
		f.Activated:Connect(function()
			Ton.play("klick")
			M.pick(id)
		end)
	end
	do
		U.button(bar, X.t("b_turn"), w - 306, 112, 144, 50, U.COL.deep, function()
			M.rotate()
		end)
		U.button(bar, X.t("b_done"), w - 154, 112, 144, 50, U.COL.violet, function()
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
	M.cancel()
	U.building(v)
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
-- ---------- Baender ziehen: ganze Strecke auf einmal, bezahlt wird pro Meter ----------
local path, tiles, meter = nil, {}, nil
local function wipe()
	path = nil
	for _, p in tiles do
		p.CFrame = CFrame.new(0, 5000, 0)
	end
	if meter then
		meter.g.Enabled = false
	end
end
local function preview()
	local n, st = 0, state()
	for i, t in path do
		local dir = if path[i + 1] then F.dirTo(t, path[i + 1]) elseif i > 1 then F.dirTo(path[i - 1], t) else M.dir
		if not B.b[t] then
			n += 1
		end
		for k = 1, 2 do -- Platte und Pfeil
			local nr = i * 2 - 2 + k
			local p = tiles[nr]
			if not p then
				p = B.part(if k == 1 then Vector3.new(C.TILE - 0.6, 0.3, C.TILE - 0.6) else Vector3.new(1.6, 0.4, 3.4), CFrame.new(), green, Enum.Material.Neon)
				p.Transparency = if k == 1 then 0.55 else 0.05
				if k == 2 then
					local w = Instance.new("SpecialMesh")
					w.MeshType = Enum.MeshType.Wedge
					w.Parent = p
				end
				tiles[nr] = p
			end
			p.CFrame = CFrame.new(B.tilePos(t) + Vector3.new(0, if k == 1 then 2.2 else 2.6, 0)) * B.turn(dir)
		end
	end
	for i = #path * 2 + 1, #tiles do
		tiles[i].CFrame = CFrame.new(0, 5000, 0)
	end
	local cost = n * price("band")
	local ok = st.money >= cost
	for i = 1, #path * 2 do
		tiles[i].Color = if ok then green else red
	end
	if not meter then
		local p = B.point(0, 0, 0)
		p.Transparency = 1
		local g, l = B.sign(p, "", Color3.new(1, 1, 1), 5, 190)
		g.MaxDistance = 1000
		l.TextSize = 24
		g.Size = UDim2.fromOffset(200, 46)
		meter = { p = p, g = g, l = l }
	end
	meter.g.Enabled = true
	meter.p.CFrame = CFrame.new(B.tilePos(path[#path]) + Vector3.new(0, 4, 0))
	meter.l.Text = X.t("belt_len", n * C.METER, cost)
	meter.l.TextColor3 = if ok then green else red
end
local function reach(t) -- Weg bis zu diesem Platz verlaengern, erst laengs, dann quer. Zurueckziehen kuerzt.
	local at = table.find(path, t)
	if at then
		for i = #path, at + 1, -1 do
			path[i] = nil
		end
		return
	end
	for _ = 1, 60 do
		local from = path[#path]
		local x, z = F.xz(from)
		local tx, tz = F.xz(t)
		local d = if math.abs(tx - x) >= math.abs(tz - z) then (if tx > x then 0 else 2) else (if tz > z then 1 else 3)
		local n = F.step(from, d)
		if not n or table.find(path, n) then
			return
		end
		table.insert(path, n)
		if n == t then
			return
		end
	end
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
	elseif M.tool == "band" then
		if not path then
			path = { t }
		else
			local n = #path
			reach(t)
			if #path ~= n then
				Ton.play("klick")
			end
		end
		preview()
	elseif not drag then
		local o = B.b[t]
		if not o then
			net:FireServer("bauen", t, M.tool, M.dir)
		elseif o.id == "band" then -- Maschine ersetzt das Band und behaelt seine Richtung
			net:FireServer("bauen", t, M.tool, o.dir)
		end
	end
end
function M.drags() -- ein Finger zieht Baender oder reisst ab, sonst schiebt er das Bild
	return M.tool == "band" or M.tool == "remove"
end
function M.press(pos)
	down = true
	M.finger = pos
	last = tileUnder(pos)
	use(last, false)
end
function M.release()
	if path then
		if #path == 1 then
			if not B.b[path[1]] then
				net:FireServer("bauen", path[1], "band", M.dir)
			end
		else
			local list = {}
			for i, t in path do
				local dir = F.dirTo(if path[i + 1] then t else path[i - 1], path[i + 1] or t)
				if i < #path or not B.b[t] then -- ein Band, in das man hineinfuehrt, behaelt seine Richtung
					table.insert(list, { t, dir })
				end
				M.dir = dir
			end
			local o = B.b[path[1]]
			if o and o.id ~= "band" and o.id ~= "rampe" and o.id ~= "windrad" then -- die Maschine gibt jetzt dort aus, wo das Band beginnt
				net:FireServer("drehen", path[1], list[1][2])
			end
			net:FireServer("strecke", list)
		end
		Ton.play("bauen")
	end
	wipe()
	down, last = false, nil
end
function M.cancel() -- zweiter Finger: doch nichts bauen
	wipe()
	down, last = false, nil
end
function M.pan(v)
	focus += Vector3.new(v.Y, 0, -v.X) * zoom * 0.0032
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
	if U.touch and not down then
		t = nil -- ohne Finger auf dem Schirm keine Vorschau
	end
	if down and t and t ~= last then
		use(t, true)
		last = t
	end
	-- Vorschau
	if path then
		clearGhost()
		arrow.Parent = nil
	elseif t and C.build[M.tool] and not B.b[t] then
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
