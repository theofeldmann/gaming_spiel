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

-- ---------- Der Planet ----------
-- Eine echte Kugel aus Terrain: aussen Meer, darin Fels, in der Mitte der gluehende Kern. Oben liegt das Land aus einzelnen Feldern.
-- Was oben auf einem Feld zu sehen ist, ist immer genau die Schicht, die man dort als naechstes abgraebt.
local function matAt(d)
	if d < 0.05 then
		return A.Grass
	end
	for _, l in C.LAYERS do
		if d < l.to - 0.01 then
			return MATERIAL[l.mat]
		end
	end
	return A.CrackedLava
end
local function column(x, z, top, depth, only) -- schreibt eine Saeule von der alten Oberflaeche bis unter den Grubenboden
	local h = top - depth
	local low, high = math.floor((top - C.DEPTH) / V) * V - 2 * V, math.ceil(top / V + 0.01) * V
	local m, o = {}, {}
	for y = 1, (high - low) / V do
		local yb = low + (y - 1) * V
		local fill = math.clamp((h - yb) / V, 0, 1)
		if fill <= 0.004 then
			m[y], o[y] = { A.Air }, { 0 }
		else
			local deep = math.max(depth, top - (yb + V))
			if depth < 0.05 and deep < V * 1.3 then -- am Hang schaut auch das Feld darunter heraus: solange niemand gegraben hat, waechst dort Rasen
				deep = 0
			end
			m[y], o[y] = { only or matAt(deep) }, { fill }
		end
	end
	T:WriteVoxels(Region3.new(Vector3.new(x - V / 2, low, z - V / 2), Vector3.new(x + V / 2, high, z + V / 2)), V, { m }, { o })
end
-- Ein Feld neu schreiben
function W.cell(g, c)
	local d = g.depth[c]
	if d then
		local x, z = G.pos(c)
		column(x, z, G.top(g.side, x, z), d)
	end
end

local stamp -- die Basis, wird nach jedem Neubau des Planeten wieder darauf gesetzt
local built, ring = 0, nil
local ISLANDS = { { 62, 200, 34 }, { 74, 128, 46 }, { 80, 250, 40 }, { 95, 170, 60 }, { 104, 95, 44 }, { 112, 265, 58 }, { 128, 205, 50 }, { 132, 130, 42 }, { 66, 160, 22 }, { 70, 232, 26 } } -- Winkel von oben, Winkel ringsum, Groesse
W.version = 0 -- zaehlt, wie oft der Planet neu gebaut wurde
function W.pit(g)
	W.version += 1
	local r = g.side
	local cx, cy = G.middle(r)
	local mid = Vector3.new(cx, cy, 0)
	if built > 0 then -- alten Planeten wegraeumen
		local ox, oy = G.middle(built)
		T:FillBall(Vector3.new(ox, oy, 0), built + 24, A.Air)
	end
	built = r
	T:FillBall(mid, r, A.Glacier) -- Meer
	for _, e in ISLANDS do
		local up, round, size = math.rad(e[1]), math.rad(e[2]), e[3] * r / 180
		local dir = Vector3.new(math.sin(up) * math.cos(round), math.cos(up), math.sin(up) * math.sin(round))
		T:FillBall(mid + dir * (r - size * 0.8), size, A.LeafyGrass)
	end
	T:FillBall(mid - Vector3.new(0, r * 0.35, 0), r * 0.665, A.Snow) -- Suedpol
	T:FillBall(mid, r - 8, A.Rock)
	T:FillBall(mid, r * 0.8, A.CrackedLava) -- Kern
	local edge = r * C.CAP
	for i = 1, G.MAX do -- Strand rund um das Land
		for k = -G.MAX // 2 + 1, G.MAX // 2 do
			local x, z = -(i - 0.5) * V, (k - 0.5) * V
			if not G.land(r, x, z) and G.land(r, x, z, 11) then
				column(x, z, G.top(r, x, z), 0, A.Sand)
			end
		end
	end
	for _, c in g.cells do
		W.cell(g, c)
	end
	stamp()
	-- leuchtende Grenze und unsichtbarer Zaun: weiter aussen kann man nicht graben
	if ring then
		ring:Destroy()
	end
	ring = Instance.new("Folder")
	ring.Name = "Grenze"
	ring.Parent = folder
	local n = 56
	local far = edge + 5
	local y = cy + math.sqrt(r * r - far * far) + 0.5
	local long = 2 * math.pi * far / n
	for q = 1, n do
		local w = (q - 0.5) / n * 2 * math.pi
		local x, z = cx + math.cos(w) * far, math.sin(w) * far
		if x < 0 then
			local cf = CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(cx, y, 0))
			W.part(Vector3.new(long * 0.72, 0.7, 0.9), cf, "b06bff", A.Neon, { CanCollide = false, CanQuery = false, CastShadow = false }).Parent = ring
			W.part(Vector3.new(long + 1, 460, 2), cf * CFrame.new(0, 170, 5), "ffffff", nil, { Transparency = 1, CanQuery = false, Name = "Zaun" }).Parent = ring
		end
	end
	-- Zaun um die Basis
	local x1 = C.DECK.x + C.DECK.w * C.TILE + 12
	local gap = math.sqrt(far * far - cx * cx) + 6 -- hier endet der Zaun auf dem Planeten
	for _, e in { { x1, 2, x1 / 2, 104 }, { x1, 2, x1 / 2, -104 }, { 2, 208, x1, 0 }, { 2, math.max(2, 104 - gap), 0, (104 + gap) / 2 }, { 2, math.max(2, 104 - gap), 0, -(104 + gap) / 2 } } do
		W.part(Vector3.new(e[1], 460, e[2]), CFrame.new(e[3], 170, e[4]), "ffffff", nil, { Transparency = 1, CanQuery = false, Name = "Zaun" }).Parent = ring
	end
end

function W.build()
	for mat, c in { Grass = "3f9a54", Ground = "6e4329", Mud = "b0633a", Rock = "7f8390", Basalt = "44425e", CrackedLava = "ff8a3c", Glacier = "2f7fd0", Sand = "e8cf94", LeafyGrass = "4f8f4a", Snow = "eef2ff", Concrete = "4b4f63", Cobblestone = "6b5f7c" } do
		T:SetMaterialColor(A[mat], hex(c))
	end
	local x1 = C.DECK.x + C.DECK.w * C.TILE
	stamp = function()
	T:FillBlock(CFrame.new((x1 + 12) / 2, -28, 0), Vector3.new(x1 + 12, 56, 208), A.Rock)
	T:FillBlock(CFrame.new((x1 + 12) / 2, -2, 0), Vector3.new(x1 + 12, 4, 208), A.Grass)
	-- Wege, Hof und Parkplaetze gehoeren zum Gelaende, sonst waechst das Gras durch sie hindurch
	local function ground(xa, xb, za, zb, mat)
		T:FillBlock(CFrame.new((xa + xb) / 2, -2, (za + zb) / 2), Vector3.new(xb - xa, 4, zb - za), mat)
	end
	ground(0, 48, -8, 8, A.Cobblestone)
	ground(4, 48, -84, -8, A.Cobblestone)
	for i, p in C.SPOT.parken do
		local a, b = if i >= 3 then 20 else 12, if i >= 3 then 12 else 8
		ground(math.max(0, p[1] - a), p[1] + a, math.max(-104, p[2] - b - p[2] % 4), p[2] + b - p[2] % 4, A.Concrete)
	end
	local w, h = C.DECK.w * C.TILE, C.DECK.h * C.TILE
	ground(C.DECK.x - 6, C.DECK.x + w + 6, -h / 2 - 6, h / 2 + 6, A.Concrete)
	ground(C.DECK.x - 2, C.DECK.x + w + 2, -h / 2 - 2, h / 2 + 2, A.Air)
	end
	stamp()
	local rock = W.model("scholle", CFrame.new()) -- Fels unter der Basis
	for _, p in rock:GetChildren() do
		p.Size = Vector3.new(x1 + 12, 150, 206)
		p.CFrame = CFrame.new((x1 + 12) / 2, -130, 0)
	end
	-- Fabrikboden
	local w, h, y = C.DECK.w * C.TILE, C.DECK.h * C.TILE, C.DECK_Y
	local mid = C.DECK.x + w / 2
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
