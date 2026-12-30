--!nonstrict
-- Alles, was man beim Graben sieht: Bewegung der Figuren, Markierung am Boden, Kapseln, die in den Rucksack fliegen,
-- automatische Spaten, Truhen, Kompass und die Raketen des Riesenroboters.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local X = require(RS.Shared.Texts)
local Models = require(RS.Shared.Models)
local B = require(script.Parent.Bild)
local Ton = require(script.Parent.Ton)
local A = {}
local me = Players.LocalPlayer
local hex = Color3.fromHex

-- ---------- Bewegung der Figur ----------
-- Schluesselbilder: Zeit 0..1, rechter Arm hoch, linker Arm hoch, Arme zur Mitte, Oberkoerper vor, Oberkoerper drehen, Ellbogen
local STYLE = {
	schaufel = { { 0, 1.1, 0.9, 0.25, 0.1, 0, 0.3 }, { 0.3, 0.75, 0.6, 0.3, 0.62, 0.1, 0.1 }, { 0.45, 0.9, 0.8, 0.3, 0.55, 0.1, 0.5 }, { 0.75, 1.9, 1.7, 0.2, -0.12, -0.85, 0.5 }, { 1, 1.1, 0.9, 0.25, 0.1, 0, 0.3 } },
	hacke = { { 0, 1.4, 1.3, 0.3, 0.05, 0, 0.5 }, { 0.42, 2.9, 2.8, 0.25, -0.3, 0.12, 0.9 }, { 0.6, 0.7, 0.6, 0.35, 0.65, -0.05, 0.05 }, { 0.72, 0.8, 0.7, 0.35, 0.6, 0, 0.1 }, { 1, 1.4, 1.3, 0.3, 0.05, 0, 0.5 } },
	kratzen = { { 0, 1.1, 0.2, 0.1, 0.45, 0, 0.3 }, { 0.35, 0.6, 0.2, 0.1, 0.8, 0.1, 0.05 }, { 0.65, 1.5, 0.3, 0, 0.4, -0.25, 0.7 }, { 1, 1.1, 0.2, 0.1, 0.45, 0, 0.3 } },
	bohren = { { 0, 0.95, 0.95, 0.3, 0.3, 0, 0.35 }, { 0.5, 0.84, 0.84, 0.3, 0.36, 0.03, 0.25 }, { 1, 0.95, 0.95, 0.3, 0.3, 0, 0.35 } },
	laser = { { 0, 1.35, 1.1, 0.3, 0.08, 0.2, 0.1 }, { 0.3, 1.5, 1.25, 0.3, -0.06, 0.2, 0.3 }, { 1, 1.35, 1.1, 0.3, 0.08, 0.2, 0.1 } },
	fegen = { { 0, 0.9, 1, 0.3, 0.3, 0.6, 0.2 }, { 0.5, 0.9, 1, 0.3, 0.35, -0.6, 0.2 }, { 1, 0.9, 1, 0.3, 0.3, 0.6, 0.2 } },
	wurf = { { 0, 1.2, 0.3, 0, 0, 0, 0.6 }, { 0.35, 3, 0.8, 0, -0.35, 0.5, 1.1 }, { 0.6, 1.2, 0.2, 0, 0.45, -0.5, 0 }, { 1, 0.6, 0.2, 0, 0, 0, 0.2 } },
}
local OF = { loeffel = "kratzen", spaten = "schaufel", sternenspaten = "schaufel", spitzhacke = "hacke", hammer = "bohren", bohrer = "bohren", laser = "laser", besen = "fegen", boeller = "wurf" }
A.HIT = { kratzen = 0.35, schaufel = 0.3, hacke = 0.6, bohren = 0.2, laser = 0.1 } -- wann das Werkzeug den Boden trifft
local JOINTS = { r = { "RightUpperArm", "RightShoulder" }, l = { "LeftUpperArm", "LeftShoulder" }, re = { "RightLowerArm", "RightElbow" }, le = { "LeftLowerArm", "LeftElbow" }, w = { "UpperTorso", "Waist" } }
local bodies = {}
local function body(ch)
	local b = bodies[ch]
	if b and (b.full or os.clock() - b.made < 2) then
		return b
	end
	b = { j = {}, made = os.clock(), full = true, t = 9, dur = 0.5, w = 0 }
	for k, e in JOINTS do
		local part = ch:FindFirstChild(e[1])
		local j = part and part:FindFirstChild(e[2])
		if j and j:IsA("Motor6D") then
			b.j[k] = { o = j, p = "C0", base = j.C0 }
		elseif j and j:IsA("AnimationConstraint") and j.Attachment0 then
			b.j[k] = { o = j.Attachment0, p = "CFrame", base = j.Attachment0.CFrame }
		else
			b.full = false
		end
	end
	bodies[ch] = b
	return b
end
function A.style(id)
	return OF[id] or "schaufel"
end
function A.strike(ch, id, dur)
	local b = body(ch)
	b.style, b.t, b.dur, b.last = STYLE[A.style(id)], 0, math.max(0.16, dur or 0.5), os.clock()
end
local function pose(list, t)
	for i = 2, #list do
		if t <= list[i][1] then
			local a, c = list[i - 1], list[i]
			local k = (t - a[1]) / (c[1] - a[1])
			k = k * k * (3 - 2 * k)
			local out = {}
			for q = 2, 7 do
				out[q - 1] = a[q] + (c[q] - a[q]) * k
			end
			return out
		end
	end
	return table.pack(table.unpack(list[#list], 2))
end
local function moveBodies(dt)
	for ch, b in bodies do
		if not ch.Parent then
			bodies[ch] = nil
		elseif b.style then
			b.t += dt / b.dur
			local busy = os.clock() - b.last < b.dur + 0.14
			b.w = math.clamp(b.w + dt * (if busy then 9 else -5), 0, 1)
			local v = pose(b.style, math.min(1, b.t))
			local w = b.w
			local function set(k, cf)
				local j = b.j[k]
				if j then
					j.o[j.p] = j.base * cf
				end
			end
			set("r", CFrame.Angles(v[1] * w, -v[3] * w, 0))
			set("l", CFrame.Angles(v[2] * w, v[3] * w, 0))
			set("re", CFrame.Angles(v[6] * w, 0, 0))
			set("le", CFrame.Angles(v[6] * w, 0, 0))
			set("w", CFrame.Angles(-v[4] * w, v[5] * w, 0))
			if w <= 0 then
				b.style = nil
			end
		end
	end
end

-- ---------- Markierung: Was kann ich hier abbauen? ----------
local mark
local function marker()
	local p = B.part(Vector3.new(4, 0.1, 4), CFrame.new(0, 5000, 0), Color3.new(1, 1, 1))
	p.Transparency = 1
	local s = Instance.new("SurfaceGui")
	s.Face, s.AlwaysOnTop, s.LightInfluence, s.CanvasSize, s.ZOffset = Enum.NormalId.Top, true, 0, Vector2.new(300, 300), 1
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Position, f.Size, f.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.88, 0.88), 0.78
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	local e = Instance.new("UIStroke")
	e.Thickness = 15
	e.Parent = f
	f.Parent = s
	s.Parent = p
	s.Adornee = p
	local g, l = B.sign(p, "", Color3.new(1, 1, 1), 4, 230)
	g.MaxDistance = 400
	mark = { p = p, f = f, e = e, l = l, g = g }
end
-- ok: "ja" gruen, "zu" rot mit Schloss, "voll" gelb
local TONE = { ja = "7df0ae", zu = "ff6b6b", voll = "ffd35c", boeller = "ff9a3c" }
function A.mark(pos, normal, radius, state, text)
	if not mark then
		marker()
	end
	if not pos then
		mark.p.CFrame, mark.g.Enabled = CFrame.new(0, 5000, 0), false
		return
	end
	local n = if normal and normal.Magnitude > 0.5 then normal else Vector3.yAxis
	local size = radius * 2 * (1 + math.sin(os.clock() * 5) * 0.03)
	mark.p.Size = Vector3.new(size, 0.1, size)
	mark.p.CFrame = CFrame.new(pos + n * 0.3) * CFrame.fromRotationBetweenVectors(Vector3.yAxis, n)
	if mark.state ~= state then
		mark.state = state
		local c = hex(TONE[state])
		mark.f.BackgroundColor3, mark.e.Color, mark.l.TextColor3 = c, c, c
	end
	mark.g.Enabled = text ~= nil
	if text and mark.l.Text ~= text then
		mark.l.Text = text
	end
end

-- Leuchtpunkte rundherum: gruen = abbaubar, rot = zu hart fuer das Werkzeug
local dots = {}
function A.dots(list)
	for i, e in list do
		local p = dots[i]
		if not p or not p.Parent then
			p = B.part(Vector3.one * 0.7, CFrame.new(), Color3.new(1, 1, 1), Enum.Material.Neon)
			p.Shape, p.Transparency = Enum.PartType.Ball, 0.15
			dots[i] = p
		end
		p.Color = if e[2] then hex("1fd655") else hex("ff2f45")
		p.CFrame = CFrame.new(e[1])
	end
	for i = #list + 1, #dots do
		dots[i].CFrame = CFrame.new(0, 5000, 0)
	end
end

-- ---------- Kapseln fliegen in den Rucksack ----------
local pool, flying = {}, {}
local streak, streakAt = 0, 0
function A.loot(pos, rows)
	local r = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if not r then
		return
	end
	local text = {}
	for i, e in rows do
		table.insert(text, "+" .. X.num(math.max(1, math.floor(e[2] + 0.5))) .. " kg " .. X.t(C.MATS[e[1]].id))
		if #flying < 14 then
			local list = pool[e[1]]
			local m = list and table.remove(list)
			if not m then
				local d = C.MATS[e[1]]
				m = Models.get(d.look, 0.8)
				if not d.baked then
					Models.tint(m, hex(d.color), d.metal)
				end
				m.Parent = B.fMisc
			end
			table.insert(flying, { m = m, mat = e[1], from = pos, t = -0.1 - i * 0.05, side = (math.random() - 0.5) * 7, spin = math.random() * 6 })
		end
	end
	if os.clock() - (A.textAt or 0) > 0.35 then
		A.textAt = os.clock()
		A.float(pos + Vector3.new(0, 3, 0), table.concat(text, "  "), hex(C.MATS[rows[1][1]].color):Lerp(Color3.new(1, 1, 1), 0.55), 24)
	end
end
-- Schrift, die aufsteigt und verblasst
local texts = {}
function A.float(pos, text, color, size, long)
	local p = B.part(Vector3.one, CFrame.new(pos), color)
	p.Transparency = 1
	local g = Instance.new("BillboardGui")
	g.Size, g.AlwaysOnTop, g.LightInfluence, g.MaxDistance = UDim2.fromOffset(420, 60), true, 0, 260
	local l = Instance.new("TextLabel")
	l.Size, l.BackgroundTransparency, l.Font, l.TextSize, l.TextColor3, l.Text = UDim2.fromScale(1, 1), 1, Enum.Font.BuilderSansExtraBold, size, color, text
	local e = Instance.new("UIStroke")
	e.Thickness, e.Color = 2.5, hex("14122a")
	e.Parent = l
	l.Parent = g
	g.Parent = p
	table.insert(texts, { p = p, l = l, e = e, t = 0, from = pos, long = long or 0.9 })
end
local function moveLoot(dt)
	local r = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	for i = #flying, 1, -1 do
		local o = flying[i]
		o.t += dt / 0.5
		if o.t >= 1 or not r then
			table.remove(flying, i)
			o.m:PivotTo(CFrame.new(0, 5000, 0))
			pool[o.mat] = pool[o.mat] or {}
			table.insert(pool[o.mat], o.m)
			if r then -- jede Kapsel klingt etwas hoeher als die vorige
				streak = if os.clock() - streakAt < 1.4 then math.min(streak + 1, 14) else 0
				streakAt = os.clock()
				Ton.play("plopp", 2 ^ (({ 0, 2, 4, 7, 9 })[streak % 5 + 1] / 12 + streak // 5))
			end
		elseif o.t > 0 then
			local k = o.t * o.t
			local p = o.from:Lerp(r.Position + Vector3.new(0, 1, 0), k) + Vector3.new(0, math.sin(o.t * math.pi) * 7, 0) + r.CFrame.RightVector * math.sin(o.t * math.pi) * o.side
			o.m:PivotTo(CFrame.new(p) * CFrame.Angles(o.spin + o.t * 9, o.t * 7, 0))
		else
			o.m:PivotTo(CFrame.new(o.from + Vector3.new(0, 0.5, 0)))
		end
	end
	for i = #texts, 1, -1 do
		local o = texts[i]
		o.t += dt / o.long
		if o.t >= 1 then
			table.remove(texts, i)
			o.p:Destroy()
		else
			o.p.CFrame = CFrame.new(o.from + Vector3.new(0, 5 * (1 - (1 - o.t) ^ 2), 0))
			local fade = math.max(0, o.t - 0.55) / 0.45
			o.l.TextTransparency, o.e.Transparency = fade, fade
		end
	end
end

-- ---------- Automatische Spaten ----------
local spades = {}
A.autos = 0
function A.auto(p, nr, pos, mat)
	local list = spades[p]
	local o = list and list[nr]
	if o then
		o.goal, o.t = pos, 0
	end
	local r = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if r and (r.Position - pos).Magnitude < 120 then
		task.delay(0.22, function()
			B.dig(pos, mat, 5)
			if p == me then
				Ton.dig(mat, 0.6)
			end
		end)
	end
end
local clock = 0
local function moveSpades(dt)
	for p, list in spades do
		if not p.Parent or not p.Character or #list ~= A.autos then
			for _, o in list do
				o.m:Destroy()
			end
			spades[p] = nil
		end
	end
	for _, p in Players:GetPlayers() do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if r and A.autos > 0 and not spades[p] then
			spades[p] = {}
			for nr = 1, A.autos do
				local m = Models.get("autospaten", 1.1)
				m.Parent = B.fMisc
				spades[p][nr] = { m = m, pos = r.Position, t = 1 }
			end
		end
		for nr, o in r and spades[p] or {} do
			o.t += dt / 0.55
			local home = r.CFrame * Vector3.new(if nr % 2 == 1 then 4.2 else -4.2, 2.4 + math.sin(clock * 2.2 + nr) * 0.4, if nr == 3 then 4 else 0.5)
			local to, tilt = home, 0.25
			if o.t < 1 and o.goal then
				to, tilt = o.goal + Vector3.new(0, 1.6 + math.sin(o.t * math.pi * 2) * 0.9, 0), math.sin(o.t * math.pi * 2) * 0.9
			end
			o.pos = o.pos:Lerp(to, 1 - math.exp(-13 * dt))
			o.m:PivotTo(CFrame.new(o.pos) * r.CFrame.Rotation * CFrame.Angles(-tilt, 0, 0))
		end
	end
end

-- ---------- Truhen und Kompass ----------
local chests = {}
function A.chests(list, net)
	local seen = {}
	for _, e in list or {} do
		seen[e[1]] = true
		if not chests[e[1]] then
			local G = require(RS.Shared.Game)
			local x, z = G.pos(e[1])
			local y = B.floor(x, z)
			local m = Models.get("schatztruhe", 0.9 + e[2] * 0.25)
			local at = CFrame.new(x, y, z) * CFrame.Angles(0, e[1] * 1.3, 0)
			m:PivotTo(at)
			m.Parent = B.fMisc
			local hit = B.point(x, y + 2, z)
			hit.Transparency = 1
			B.prompt(hit, "e_chest", 16, 0, function()
				net:FireServer("truhe", e[1])
			end, "truhe" .. e[2])
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = hex("ffd35c"), 16, 2.5
			l.Parent = hit
			B.sign(hit, X.t("truhe" .. e[2]), hex("ffd35c"), 5, 170)
			chests[e[1]] = { m = m, hit = hit, at = at, t = 0 }
			B.burst(Vector3.new(x, y + 1, z), hex("ffd35c"), 12, 24)
			Ton.play("fund")
		end
	end
	for c, o in chests do
		if not seen[c] then
			o.m:Destroy()
			o.hit:Destroy()
			chests[c] = nil
		end
	end
end
function A.opened(pos, kind, v, rows, who)
	local m = Models.get("schatztruhe_auf", 0.9 + kind * 0.25)
	m:PivotTo(CFrame.new(pos - Vector3.new(0, 1, 0)))
	m.Parent = B.fMisc
	Ton.play("schatz")
	for i = 0, 3 do
		task.delay(i * 0.14, function()
			B.burst(pos + Vector3.new(0, 1.5, 0), hex(if i % 2 == 0 then "ffd35c" else "fff0b0"), 9, 34)
		end)
	end
	A.float(pos + Vector3.new(0, 5, 0), "+" .. X.num(v) .. " $", hex("ffe08a"), 44, 2.2)
	local out = {}
	for _, e in rows do
		table.insert(out, X.num(e[2]) .. " kg " .. X.t(C.MATS[e[1]].id))
	end
	A.float(pos + Vector3.new(0, 2.6, 0), table.concat(out, ", "), Color3.new(1, 1, 1), 24, 2.4)
	task.delay(3, function()
		m:Destroy()
	end)
	return who
end
local needle
function A.compass(pos, open)
	if not needle then
		local p = B.point(0, 5000, 0)
		p.Transparency = 1
		local g, l = B.sign(p, "", hex("ffd35c"), 3, 150)
		g.MaxDistance = math.huge
		needle = { p = p, l = l, g = g }
	end
	needle.pos = if open then nil else pos
	needle.p.CFrame = CFrame.new(needle.pos or Vector3.new(0, 5000, 0))
	needle.g.Enabled = needle.pos ~= nil
end

function A.goal() -- wohin der Pfeil zeigt
	return needle and needle.pos
end

-- ---------- Raketen des Riesenroboters und Drohne ----------
local flames = {}
local function fire(root)
	local out = {}
	for _, x in { -4.6, 4.6 } do
		local a = Instance.new("Attachment")
		a.Position = Vector3.new(x, -C.CAR.titan.seat - 2, 0)
		a.Parent = root
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/fire_main.dds"
		e.Color = ColorSequence.new(hex("ffd27a"), hex("ff5a1e"))
		e.LightEmission, e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = 1, 40, NumberRange.new(0.25, 0.5), NumberRange.new(14, 26), Vector2.new(9, 9)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 0.6) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
		e.Parent = a
		table.insert(out, a)
	end
	return out
end
local function moveFlames()
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart")
		local has = false
		for _, m in ch and ch:GetChildren() or {} do
			has = has or m:GetAttribute("Auto") == "titan"
		end
		if has and r and not flames[r] then
			flames[r] = fire(r)
		elseif r and flames[r] then
			if not has then
				for _, a in flames[r] do
					a:Destroy()
				end
				flames[r] = nil
			else
				local up = math.abs(r.AssemblyLinearVelocity.Y) > 3
				for _, a in flames[r] do
					a:FindFirstChildWhichIsA("ParticleEmitter").Rate = if up then 120 else 26
				end
			end
		end
	end
	for r in flames do
		if not r.Parent then
			flames[r] = nil
		end
	end
end
function A.drone(p)
	local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if not r then
		return
	end
	local m = Models.get("drohne", 1.2)
	m.Parent = B.fMisc
	Ton.play("rakete")
	local from = r.Position + Vector3.new(0, 7, 0)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 3 do
			local k = (os.clock() - t0) / 3
			local p2 = if k < 0.3 then from + Vector3.new(0, 24 * (0.3 - k), 0) else from:Lerp(B.SKY, ((k - 0.3) / 0.7) ^ 2)
			m:PivotTo(CFrame.new(p2) * CFrame.Angles(0, k * 5, 0))
			task.wait()
		end
		m:Destroy()
	end)
end
function A.reset()
	for _, o in chests do
		o.m:Destroy()
		o.hit:Destroy()
	end
	chests = {}
	A.compass(nil)
	A.mark(nil)
	A.autos = 0
end

-- Strahl des Alien-Lasers
local ray
function A.beam(ch, to)
	local hand = ch and (ch:FindFirstChild("RightHand") or ch:FindFirstChild("HumanoidRootPart"))
	if not hand then
		return
	end
	if not ray then
		ray = B.part(Vector3.one, CFrame.new(0, 5000, 0), hex("7dffd0"), Enum.Material.Neon)
		ray.Transparency = 0.15
	end
	local from = hand.Position
	ray.Size = Vector3.new(0.35, 0.35, math.max(1, (to - from).Magnitude))
	ray.CFrame = CFrame.lookAt((from + to) / 2, to)
	A.rayTill = os.clock() + 0.12
end
-- leichter Ruck der Kamera, wenn etwas Schweres zuschlaegt
local kick = 0
function A.kick(v)
	kick = math.min(1.2, kick + v)
end
local tFlame = 0
function A.step(dt)
	clock += dt
	moveBodies(dt)
	moveLoot(dt)
	moveSpades(dt)
	tFlame += dt
	if tFlame > 0.2 then
		tFlame = 0
		moveFlames()
	end
	for _, o in chests do -- Truhen huepfen ein wenig, damit man sie sieht
		o.t += dt
		o.look = (o.look or 0) - dt
		if o.look < 0 then -- wird darunter weitergegraben, sinkt die Truhe mit
			o.look = 0.6
			local p = o.at.Position
			local y = B.floor(p.X, p.Z)
			if y < p.Y - 0.2 then
				o.at = CFrame.new(p.X, y, p.Z) * o.at.Rotation
				o.hit.CFrame = CFrame.new(p.X, y + 2, p.Z)
			end
		end
		o.m:PivotTo(o.at * CFrame.new(0, math.max(0, math.sin(o.t * 3.2)) * 0.5, 0) * CFrame.Angles(0, 0, math.sin(o.t * 9) * 0.05 * math.max(0, math.sin(o.t * 3.2))))
	end
	if A.rayTill and os.clock() > A.rayTill then
		A.rayTill = nil
		ray.CFrame = CFrame.new(0, 5000, 0)
	end
	local r = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if needle and needle.pos and r then
		needle.l.Text = "🧭 " .. X.t("meter", math.floor((needle.pos - r.Position).Magnitude / 3))
	end
	local h = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
	if h then
		kick = math.max(0, kick - dt * 5)
		h.CameraOffset = if kick > 0.01 then Vector3.new((math.random() - 0.5) * kick, (math.random() - 0.5) * kick, 0) else Vector3.zero
	end
end
return A
