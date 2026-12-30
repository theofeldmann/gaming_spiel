--!nonstrict
-- Zeigt die Kapseln auf dem Boden und die kleinen Helfer. Der Server sagt, was wo liegt, hier wird nur bewegt.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Models = require(RS.Shared.Models)
local B = require(script.Parent.Bild)
local Ton = require(script.Parent.Ton)
local K = { pods = {}, minis = {} }
local AWAY = CFrame.new(0, 5000, 0)
local folder = Instance.new("Folder")
folder.Name = "Kapseln"
folder.Parent = workspace
local pool, flying = {}, {}

local function ground(x, z, from)
	local hit = workspace:Raycast(Vector3.new(x, (from or 0) + 8, z), Vector3.new(0, -90, 0), B.ground)
	return if hit then hit.Position.Y else 0
end
local function get(mat, big)
	local key = mat * 10 + big
	local list = pool[key]
	if list and #list > 0 then
		return table.remove(list), key
	end
	local d = C.MATS[mat]
	local m = Models.get(d.look, 0.75 + big * 0.35)
	if not d.baked then
		Models.tint(m, Color3.fromHex(d.color), d.metal)
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		end
	end
	m.Parent = folder
	return m, key
end
local function put(o)
	o.m:PivotTo(AWAY)
	pool[o.key] = pool[o.key] or {}
	table.insert(pool[o.key], o.m)
end
local function size(n)
	return if n < 6 then 0 elseif n < 20 then 1 elseif n < 60 then 2 else 3
end

function K.news(add, gone, minis)
	local now = os.clock()
	for _, e in gone do
		local o = K.pods[e[1]]
		if o then
			K.pods[e[1]] = nil
			if e[2] == 0 then
				put(o)
			else
				o.t, o.who = now, e[2]
				table.insert(flying, o)
			end
		end
	end
	for _, e in add do
		local id, mat, n = e[1], e[2], e[3]
		local o = K.pods[id]
		local s = size(n)
		if o and (o.size ~= s or o.mat ~= mat) then
			put(o)
			o.m, o.key = get(mat, s)
			o.size, o.mat, o.still = s, mat, nil
		elseif not o then
			o = { size = s, mat = mat, x = e[4], z = e[6], from = e[5], a = math.random() * 6.28, t = now }
			o.m, o.key = get(mat, s)
			o.y = ground(o.x, o.z, 0)
			K.pods[id] = o
		end
	end
	for i, e in minis do
		local o = K.minis[i]
		if not o or o.kind ~= e[1] then
			if o then
				o.m:Destroy()
			end
			o = { kind = e[1], m = Models.get(if e[1] == 2 then "mini_flug" else "mini_fahr", 1.25), look = Vector3.zAxis, pos = Vector3.new(e[2], 3, e[3]) }
			for _, p in o.m:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
				end
			end
			o.m.Parent = folder
			K.minis[i] = o
		end
		o.goal = Vector3.new(e[2], 0, e[3])
		o.full = e[4] == 1
	end
	for i = #K.minis, #minis + 1, -1 do
		K.minis[i].m:Destroy()
		K.minis[i] = nil
	end
end
function K.clear()
	for _, o in K.pods do
		put(o)
	end
	for _, o in flying do
		put(o)
	end
	for _, o in K.minis do
		o.m:Destroy()
	end
	K.pods, K.minis = {}, {}
	flying = {}
end

local tGround = 0
function K.step(dt)
	local now = os.clock()
	tGround += dt
	local check = tGround > 0.6
	if check then
		tGround = 0
	end
	for _, o in K.pods do
		if check then -- der Boden darunter kann inzwischen tiefer sein
			local y = ground(o.x, o.z, 0)
			if math.abs(y - o.y) > 0.2 then
				o.from, o.y, o.t, o.still = o.y, y, now, nil
			end
		end
		if not o.still then
			local k = math.clamp((now - o.t) / 0.5, 0, 1)
			local y = o.from + (o.y - o.from) * k + math.sin(k * math.pi) * 5
			o.m:PivotTo(CFrame.new(o.x, y, o.z) * CFrame.Angles((1 - k) * 7, o.a, 0))
			o.still = k >= 1
		end
	end
	for i = #flying, 1, -1 do
		local o = flying[i]
		local k = (now - o.t) / 0.28
		local to
		if o.who > 0 then
			local p = Players:GetPlayerByUserId(o.who)
			local r = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			to = r and r.Position
		else
			local m = K.minis[-o.who]
			to = m and m.pos
		end
		if k >= 1 or not to then
			table.remove(flying, i)
			put(o)
			if o.who == Players.LocalPlayer.UserId then
				Ton.play("fegen")
			end
		else
			local from = Vector3.new(o.x, o.y, o.z)
			o.m:PivotTo(CFrame.new(from:Lerp(to, k * k) + Vector3.new(0, math.sin(k * math.pi) * 3, 0)) * CFrame.Angles(k * 6, o.a, 0))
		end
	end
	for i, o in K.minis do
		local flat = Vector3.new(o.goal.X - o.pos.X, 0, o.goal.Z - o.pos.Z)
		local y = ground(o.goal.X, o.goal.Z, 0)
		if o.kind == 2 then
			y += 5 + math.sin(now * 2.4 + i) * 0.6
		else
			y += 0.1
		end
		if flat.Magnitude > 0.4 then
			o.look = o.look:Lerp(flat.Unit, 1 - math.exp(-7 * dt))
		end
		o.pos = o.pos:Lerp(Vector3.new(o.goal.X, y, o.goal.Z), 1 - math.exp(-6 * dt))
		if o.look.Magnitude > 0.01 then
			local tilt = if o.kind == 2 then CFrame.Angles(math.min(0.3, flat.Magnitude * 0.05), 0, 0) else CFrame.new()
			o.m:PivotTo(CFrame.lookAlong(o.pos, -o.look) * tilt)
		end
	end
end
return K
