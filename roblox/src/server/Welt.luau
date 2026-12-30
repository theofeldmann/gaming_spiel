--!nonstrict
-- Baut die schwebende Erde aus Roblox-Terrain und den festen Teil der Welt.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local G = require(RS.Shared.Game)
local Models = require(RS.Shared.Models)
local W = {}
local T = workspace.Terrain
local A = Enum.Material
local V = C.CELL
local LEVELS = C.DEPTH // V
local FLOOR = 2 -- Schichten gluehender Boden darunter
local MATERIAL = { erde = A.Ground, lehm = A.Mud, stein = A.Rock, tief = A.Basalt }
local folder = Instance.new("Folder")
folder.Name = "Welt"
folder.Parent = workspace
W.folder = folder

local function hex(h)
	return Color3.fromHex(h)
end

function W.part(size, cf, color, material, props)
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.CFrame, p.Color, p.Material = true, size, cf, hex(color), material or A.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props or {} do
		p[k] = v
	end
	p.Parent = folder
	return p
end

function W.model(name, cf, scale)
	local m = Models.get(name, scale)
	m:PivotTo(cf)
	m.Parent = folder
	return m
end

local function voxel(depth, level) -- level 1 = oberste Schicht
	local o = math.clamp((level * V - depth) / V, 0, 1)
	if o <= 0.01 then
		return A.Air, 0
	end
	if level == 1 and depth < 0.4 then
		return A.Grass, o
	end
	for _, l in C.LAYERS do
		if level * V <= l.to then
			return MATERIAL[l.mat], o
		end
	end
	return A.Basalt, o
end

-- Ein Feld neu schreiben
function W.cell(g, c)
	local x, z = G.pos(c)
	local d = g.depth[c]
	if not d then
		return
	end
	local m, o = {}, {}
	for y = 1, LEVELS do
		local a, b = voxel(d, LEVELS - y + 1)
		m[y], o[y] = { a }, { b }
	end
	T:WriteVoxels(Region3.new(Vector3.new(x - V / 2, -C.DEPTH, z - V / 2), Vector3.new(x + V / 2, 0, z + V / 2)), V, { m }, { o })
end

-- Die ganze Grube mit Rand neu aufbauen
local under
local widest = 0
function W.pit(g)
	local n, rim = g.side, 3
	if n < widest then -- von vorn mit kleinerem Team: alten Rand wegraeumen
		local w = (widest + 2 * rim) * V
		T:FillBlock(CFrame.new(-w / 2, -28, 0), Vector3.new(w, 56, w), A.Air)
	end
	widest = n
	local nx, nz, ny = n + rim, n + 2 * rim, LEVELS + FLOOR
	local m, o = table.create(nx), table.create(nx)
	for ix = 1, nx do
		m[ix], o[ix] = table.create(ny), table.create(ny)
		local i = nx - ix + 1
		for y = 1, ny do
			local a, b = table.create(nz), table.create(nz)
			for iz = 1, nz do
				local k = iz - rim - n // 2
				local d = 0
				if i <= n and k > -n // 2 and k <= n // 2 then
					d = g.depth[G.cell(i, k)] or 0
				end
				if y <= FLOOR then
					a[iz], b[iz] = A.CrackedLava, 1
				else
					a[iz], b[iz] = voxel(d, ny - y + 1)
				end
			end
			m[ix][y], o[ix][y] = a, b
		end
	end
	local z = (n // 2 + rim) * V
	T:WriteVoxels(Region3.new(Vector3.new(-nx * V, -ny * V, -z), Vector3.new(0, 0, z)), V, m, o)
	-- Fels darunter und unsichtbarer Zaun aussen herum
	local x1 = C.DECK.x + C.DECK.w * C.TILE + 12
	local long, wide = x1 + nx * V, math.max(z * 2, 212)
	if not under then
		under = { rock = W.model("scholle", CFrame.new()), wall = {} }
		for q = 1, 4 do
			under.wall[q] = W.part(Vector3.one, CFrame.new(), "ffffff", nil, { Transparency = 1, CanQuery = false, Name = "Zaun" })
		end
	end
	for _, p in under.rock:GetChildren() do
		p.Size = Vector3.new(long, 170, wide)
		p.CFrame = CFrame.new((x1 - nx * V) / 2, -ny * V - 84, 0)
	end
	local cx, half = (x1 - nx * V) / 2, wide / 2
	local box = { { long, 2, cx, half }, { long, 2, cx, -half }, { 2, wide, x1, 0 }, { 2, wide, -nx * V, 0 } }
	for q, e in box do
		under.wall[q].Size = Vector3.new(e[1], 400, e[2])
		under.wall[q].CFrame = CFrame.new(e[3], 120, e[4])
	end
end

function W.build()
	for mat, c in { Grass = "3f9a54", Ground = "6e4329", Mud = "b0633a", Rock = "7f8390", Basalt = "44425e", CrackedLava = "ff8a3c", Concrete = "4b4f63", Cobblestone = "6b5f7c" } do
		T:SetMaterialColor(A[mat], hex(c))
	end
	local x1 = C.DECK.x + C.DECK.w * C.TILE
	T:FillBlock(CFrame.new((x1 + 12) / 2, -28, 0), Vector3.new(x1 + 12, 56, 208), A.Rock)
	T:FillBlock(CFrame.new((x1 + 12) / 2, -2, 0), Vector3.new(x1 + 12, 4, 208), A.Grass)
	-- Wege, Hof und Parkplaetze gehoeren zum Gelaende, sonst waechst das Gras durch sie hindurch
	local function ground(xa, xb, za, zb, mat)
		T:FillBlock(CFrame.new((xa + xb) / 2, -2, (za + zb) / 2), Vector3.new(xb - xa, 4, zb - za), mat)
	end
	ground(0, 48, -8, 8, A.Cobblestone)
	ground(4, 48, -84, -8, A.Cobblestone)
	for i, p in C.SPOT.parken do
		local a, b = if i == 3 then 20 else 12, if i == 3 then 12 else 8
		ground(p[1] - a, p[1] + a, p[2] - b - p[2] % 4, p[2] + b - p[2] % 4, A.Concrete)
	end
	-- Fabrikboden
	local w, h, y = C.DECK.w * C.TILE, C.DECK.h * C.TILE, C.DECK_Y
	local mid = C.DECK.x + w / 2
	ground(C.DECK.x - 6, C.DECK.x + w + 6, -h / 2 - 6, h / 2 + 6, A.Concrete)
	ground(C.DECK.x - 2, C.DECK.x + w + 2, -h / 2 - 2, h / 2 + 2, A.Air)
	W.part(Vector3.new(w + 4, 4, h + 4), CFrame.new(mid, y - 2.05, 0), "2a2d3f", A.Metal, { Name = "Rahmen" })
	W.part(Vector3.new(w, 2, h), CFrame.new(mid, y - 1, 0), "70768f", A.DiamondPlate, { Name = "Fabrikboden" })
	for _, s in { -1, 1 } do
		W.part(Vector3.new(w + 4, 0.3, 0.5), CFrame.new(mid, y, s * (h / 2 + 1.4)), "a45cff", A.Neon, { CanCollide = false, CastShadow = false })
		W.part(Vector3.new(0.5, 0.3, h + 4), CFrame.new(mid + s * (w / 2 + 1.4), y, 0), "a45cff", A.Neon, { CanCollide = false, CastShadow = false })
	end
	local function at(s, turn, up)
		return CFrame.new(s[1], up or 0, s[2]) * CFrame.Angles(0, turn or 0, 0)
	end
	W.model("zentrale", at(C.SPOT.zentrale))
	W.part(Vector3.new(13, 14, 13), at(C.SPOT.zentrale, 0, 7), "000000", nil, { Transparency = 1, Name = "Zentrale" })
	for id, glow in { dinge = "ffb84d", maschinen = "5ef2ff", figur = "ff7ad9" } do
		local s = C.SPOT[id]
		W.model("laden_" .. id, at(s, 0, 0.1))
		local box = W.part(Vector3.new(8, 10, 5), at(s, 0, 5), "000000", nil, { Transparency = 1, Name = "Laden" })
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = hex(glow), 20, 1.2
		l.Parent = box
	end
	W.model("luke_verkauf", at(C.SPOT.verkauf, 0, 1.1))
	W.model("luke_station", at(C.SPOT.station, 0, 1.1))
	for _, s in { C.SPOT.verkauf, C.SPOT.station } do
		W.part(Vector3.new(5, 7, 5), at(s, 0, 3.5), "000000", nil, { Transparency = 1, Name = "Luke" })
	end
	for _, e in { { 6, 12 }, { 6, -10 }, { 44, 12 }, { 46, -28 }, { 3, -28 }, { 46, -60 }, { 4, -60 }, { 44, 68 }, { 6, 68 }, { 90, 86, 60 }, { 90, -86, 60 }, { 170, 86, 60 }, { 170, -86, 60 } } do
		W.model("laterne", at(e, 0, 1.4))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = hex("ffc27a"), e[3] or 34, 1.6
		l.Parent = W.part(Vector3.one, CFrame.new(e[1], 11, e[2]), "000000", nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	end
	-- Gruen am Rand
	local r = Random.new(5)
	for _ = 1, 34 do
		local side = if r:NextNumber() < 0.5 then -1 else 1
		local kind = r:NextInteger(1, 6)
		local name = if kind <= 3 then "baum" .. kind elseif kind == 4 then "busch" elseif kind == 5 then "fels" else "blume"
		W.model(name, CFrame.new(r:NextNumber(2, x1 + 6), if kind <= 3 then 1.5 else 0.3, side * r:NextNumber(89, 100)) * CFrame.Angles(0, r:NextNumber(0, 6.2), 0), r:NextNumber(0.8, 1.35))
	end
	local s = Instance.new("SpawnLocation")
	s.Anchored, s.Size, s.Transparency, s.CanCollide, s.Neutral, s.Duration = true, Vector3.new(10, 1, 10), 1, false, true, 0
	s.CFrame = CFrame.new(C.SPOT.start[1], 1, C.SPOT.start[2]) * CFrame.Angles(0, math.pi / 2, 0)
	s.Parent = folder
end
return W
