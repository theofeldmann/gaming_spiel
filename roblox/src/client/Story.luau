--!nonstrict
-- Die Geschichte vor dem Anfang: eine kleine Buehne hoch ueber der Welt, acht kurze Szenen.
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local X = require(RS.Shared.Texts)
local C = require(RS.Shared.Config)
local Models = require(RS.Shared.Models)
local Ton = require(script.Parent.Ton)
local B = require(script.Parent.Bild)
local U = require(script.Parent.Ui)
local S = { on = false }
local O = Vector3.new(0, 1400, 0) -- hier steht die Buehne
local function at(x, y, z, turn)
	return CFrame.new(O + Vector3.new(x, y, z)) * CFrame.Angles(0, turn or 0, 0)
end
local function v(x, y, z)
	return O + Vector3.new(x, y, z)
end

local function stage()
	local f = Instance.new("Folder")
	f.Name = "Buehne"
	f.Parent = B.fMisc
	local function box(size, cf, color, mat)
		return B.part(size, cf, Color3.fromHex(color), mat, f)
	end
	local function model(name, cf, k)
		local m = Models.get(name, k)
		m:PivotTo(cf)
		m.Parent = f
		return m
	end
	box(Vector3.new(120, 2, 70), at(0, -1, 0), "3a2440", Enum.Material.WoodPlanks)
	box(Vector3.new(70, 2.4, 22), at(0, 0.6, -14), "5b2f52", Enum.Material.WoodPlanks)
	box(Vector3.new(70, 0.3, 0.4), at(0, 1.7, -2.9), "ffb84d", Enum.Material.Neon)
	for i = -11, 11 do -- Vorhang
		local p = box(Vector3.new(6, 46, 6), at(i * 5.2, 20, -30 + (i % 2) * 1.4), if i % 2 == 0 then "5a1f6e" else "6f2a88", Enum.Material.Fabric)
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(46, 6, 6)
		p.CFrame = at(i * 5.2, 20, -30 + (i % 2) * 1.4) * CFrame.Angles(0, 0, math.pi / 2)
	end
	for _, e in { { -22, "ffd9a0" }, { 0, "c9a0ff" }, { 22, "ffd9a0" } } do
		local lamp = box(Vector3.new(2, 2, 2), at(e[1], 34, 4), "ffe9c4", Enum.Material.Neon)
		local l = Instance.new("SpotLight")
		l.Color, l.Range, l.Brightness, l.Angle, l.Face = Color3.fromHex(e[2]), 60, 2.4, 60, Enum.NormalId.Bottom
		l.Parent = lamp
		local g = Instance.new("PointLight")
		g.Color, g.Range, g.Brightness = Color3.fromHex(e[2]), 50, 0.6
		g.Parent = lamp
	end
	local A = { f = f }
	-- Graf Langfinger mit Haus, Baronin Schatten mit Bagger, dazwischen der Pokal
	A.haus = model("gartenhaus", at(-30, 1.9, -20, 0.4), 0.62)
	A.rad = model("schaufelrad", at(30, 1.8, -20, -0.7), 0.36)
	box(Vector3.new(4, 6, 4), at(0, 4.4, -18), "e9e4f5", Enum.Material.Marble)
	A.pokal = model("pokal", at(0, 7.4, -18), 2.4)
	A.graf = model("dieb", at(-18, 1.8, -12, 0.25), 1.35)
	-- Hut und Feder haengen an der Figur und huepfen mit
	local function wear(m, k, size, cf, color, shape)
		local p = box(size * k, m:GetPivot() * CFrame.new(cf.Position * k) * cf.Rotation, color)
		if shape == "rund" then
			p.Shape = Enum.PartType.Cylinder
		else
			local s = Instance.new("SpecialMesh")
			s.MeshType = Enum.MeshType.Sphere
			s.Parent = p
		end
		p.Parent = m
	end
	local up = CFrame.Angles(0, 0, math.pi / 2)
	wear(A.graf, 1.35, Vector3.new(0.35, 5.4, 5.4), CFrame.new(0, 8.1, 0.1) * up, "1b1a26", "rund")
	wear(A.graf, 1.35, Vector3.new(3.4, 3.7, 3.7), CFrame.new(0, 9.8, 0.1) * up, "1b1a26", "rund")
	wear(A.graf, 1.35, Vector3.new(0.7, 3.85, 3.85), CFrame.new(0, 8.6, 0.1) * up, "8a48dc", "rund")
	A.baronin = model("dieb", at(18, 1.8, -12, -0.25), 1.15)
	wear(A.baronin, 1.15, Vector3.new(0.5, 4.6, 1.5), CFrame.new(1.7, 9.4, -0.6) * CFrame.Angles(-0.35, 0, -0.45), "c23fa6")
	wear(A.baronin, 1.15, Vector3.new(0.4, 3.4, 1.1), CFrame.new(1.2, 9, -1) * CFrame.Angles(-0.7, 0, -0.2), "7a2f8f")
	A.jury = {}
	box(Vector3.new(24, 4, 4), at(0, 2, 20), "4b2c5e", Enum.Material.Wood)
	for i = -1, 1 do
		table.insert(A.jury, { m = model("krause", at(i * 7, 6, 21, math.pi), 1.5), cf = at(i * 7, 6, 21, math.pi), k = i + 2 })
	end
	A.flink = model("dieb", at(0, 1.8, -8), 0.85)
	A.loeffel = model("loeffel", at(0, 11, -8), 1.5)
	A.crowd = {}
	local r = Random.new(3)
	for i = 1, 9 do
		local cf = at(-24 + i * 4.8 + r:NextNumber(-1, 1), 0, 31 + r:NextNumber(0, 5), math.pi + r:NextNumber(-0.3, 0.3))
		table.insert(A.crowd, { m = model("dieb", cf, r:NextNumber(0.7, 1)), cf = cf, k = i })
	end
	A.extra = { { m = A.graf, cf = at(-18, 1.8, -12, 0.25), k = 1 }, { m = A.baronin, cf = at(18, 1.8, -12, -0.25), k = 3 } }
	return A
end

function S.play(done)
	if S.on then
		return
	end
	S.on = true
	U.close()
	U.hud.Visible = false
	local cam = workspace.CurrentCamera
	local A = stage()
	local sky = B.SKY
	local shots = { -- Text, Kamera von, Kamera nach, Blick, was passiert
		{ "i1", v(0, 26, 58), v(0, 19, 44), v(0, 9, -14) },
		{ "i2", v(-26, 11, 12), v(-20, 9, 8), v(-22, 8, -16), to = { v(18, 11, 12), v(22, 9, 8), v(22, 8, -16) } },
		{ "i3", v(6, 7, 14), v(2, 9, 7), v(0, 8, -8), spoon = true },
		{ "i4", v(0, 16, 4), v(0, 13, 6), v(0, 5, 26), laugh = true },
		{ "i5", v(-5, 5, 6), v(-3, 6, 3), v(0, 8.5, -8), spoon = true, hop = true },
		{ "i6", v(0, 9, 8), v(4, 9, 10), v(0, 7.5, 21), laugh = true },
		{ "i7", Vector3.new(10, 90, -120), Vector3.new(40, 130, -190), sky, sky = true },
		{ "i8", Vector3.new(80, 70, 80), Vector3.new(34, 14, 14), Vector3.new(-20, 0, 0), sky = true },
	}
	local gui = U.make("Frame", U.gui, { Size = UDim2.new(1, 0, 1, 130), Position = UDim2.fromOffset(0, -130), BackgroundTransparency = 1, ZIndex = 30 })
	U.make("Frame", gui, { Position = UDim2.fromOffset(-300, -100), Size = UDim2.new(1, 600, 0, 260), BackgroundColor3 = Color3.new(), BorderSizePixel = 0 })
	U.make("Frame", gui, { Position = UDim2.new(0, -300, 1, -170), Size = UDim2.new(1, 600, 0, 370), BackgroundColor3 = Color3.new(), BorderSizePixel = 0 }) -- bis an den Rand des Handys
	local low = U.make("Frame", gui, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 170), BackgroundColor3 = Color3.new(), BorderSizePixel = 0 })
	local text = U.make("TextLabel", low, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.new(1, -80, 0, 80), BackgroundTransparency = 1, Font = Enum.Font.BuilderSansBold, TextSize = 32, TextColor3 = U.COL.text, TextWrapped = true, Text = "" })
	local n, go, stop = 0, false, false
	local nextB = U.button(low, X.t("next"), 0, 0, 200, 48, U.COL.deep, function()
		go = true
	end)
	nextB.AnchorPoint, nextB.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -16)
	local skip = U.button(low, X.t("skip"), 0, 0, 200, 48, U.COL.card2, function()
		stop = true
	end)
	skip.AnchorPoint, skip.Position = Vector2.new(1, 1), UDim2.new(1, -24, 1, -16)
	S.next = function()
		go = true
	end
	S.skip = function()
		stop = true
	end
	cam.CameraType = Enum.CameraType.Scriptable
	local shot, t0, clock = nil, 0, 0
	local con = Run.RenderStepped:Connect(function(dt)
		clock += dt
		if not shot then
			return
		end
		local t = os.clock() - t0
		local a, b, look = shot[2], shot[3], shot[4]
		local k = math.clamp(t / 7, 0, 1)
		if shot.to and t > 3.4 then
			a, b, look = shot.to[1], shot.to[2], shot.to[3]
			k = math.clamp((t - 3.4) / 4, 0, 1)
		end
		cam.CameraType = Enum.CameraType.Scriptable -- Roblox stellt das beim Erscheinen der Figur zurueck
		cam.CFrame = CFrame.lookAt(a:Lerp(b, 1 - (1 - k) ^ 2), look)
		local full = X.t(shot[1])
		text.MaxVisibleGraphemes = math.floor(t * 38)
		if text.Text ~= full then
			text.Text = full
		end
		local hop = if shot.laugh then 1 else 0.12
		for _, list in { A.jury, A.crowd, A.extra } do
			for _, e in list do
				e.m:PivotTo(e.cf * CFrame.new(0, math.abs(math.sin(clock * (if shot.laugh then 9 else 2) + e.k)) * hop, 0) * CFrame.Angles(0, 0, math.sin(clock * 7 + e.k) * 0.07 * hop))
			end
		end
		local jump = if shot.hop then math.abs(math.sin(clock * 5)) * 1.4 else 0
		A.flink:PivotTo(at(0, 1.8 + jump, -8, math.sin(clock * 1.5) * 0.12))
		local shine = if shot.spoon then 12 + math.sin(clock * 2) * 0.4 + jump else 11
		A.loeffel:PivotTo(at(0, shine, -8, clock * 1.6))
		A.pokal:PivotTo(at(0, 7.4, -18, clock * 0.7))
	end)
	task.spawn(function()
		for i, s in shots do
			n, go = i, false
			shot, t0 = s, os.clock()
			text.MaxVisibleGraphemes = 0
			nextB.Text = X.t(if i == #shots then "start" else "next")
			skip.Text = X.t("skip")
			if s.laugh then
				Ton.play("wurf")
			end
			while not go and not stop and os.clock() - t0 < 10 do
				task.wait()
			end
			if stop then
				break
			end
		end
		con:Disconnect()
		gui:Destroy()
		A.f:Destroy()
		cam.CameraType = Enum.CameraType.Custom
		U.hud.Visible = true
		S.on = false
		done()
	end)
end
return S
