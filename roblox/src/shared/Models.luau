--!nonstrict
-- Findet die in Studio importierten Blender-Modelle, richtet sie aus und stellt sie allen bereit.
-- Fehlt der Import, baut es einfache Ersatzformen, damit das Spiel trotzdem laeuft.
local RS = game:GetService("ReplicatedStorage")
local Data = require("./ModelData")
local M = {}
local FOLDER = "FertigeModelle"
local BASIC = { signal = "8a48dc", dark = "343848", metal = "c6cad2", yellow = "e9a52b", wood = "8f5c39", leaf = "3b8f4a", stone = "8b8e98", brick = "bf4f3a" }
local LOOK = { baum1 = "leaf", baum2 = "leaf", baum3 = "leaf", busch = "leaf", bagger = "yellow", gartenhaus = "wood", kiste = "wood", zaun = "wood", ofen = "brick", ziegelpresse = "brick", fels = "stone", scholle = "dark", zentrale = "metal", band = "dark", dieb = "dark", walzwerk = "yellow" }

-- Aus den Positionen im Import lesen, wie er gedreht und vergroessert wurde
local function measure(parts)
	local a0, p0, n = Vector3.zero, Vector3.zero, 0
	for _, e in parts do
		a0 += e.at
		p0 += e.part.Position
		n += 1
	end
	a0 /= n
	p0 /= n
	local best, turn, size = -math.huge, CFrame.new(), 1
	for q = 0, 3 do
		local r = CFrame.Angles(0, q * math.pi / 2, 0)
		local dot, len = 0, 0
		for _, e in parts do
			local a = r * (e.at - a0)
			dot += a:Dot(e.part.Position - p0)
			len += a:Dot(a)
		end
		if dot / len > best then
			best, turn, size = dot / len, r, dot / len
		end
	end
	return turn, size
end

local function find()
	local groups = {}
	for _, place in { workspace, RS, game:GetService("ServerStorage") } do
		for _, d in place:GetDescendants() do
			if d:IsA("MeshPart") then
				-- Studio haengt beim Import manchmal "_Node" an oder packt das Teil in ein gleichnamiges Modell
				local name, part = nil, nil
				for _, text in { d.Name, d.Parent and d.Parent.Name or "" } do
					text = string.gsub(string.gsub(text, "_Node%d*$", ""), "%.%d+$", "")
					local n, q = string.match(text, "^(.-)__(.+)$")
					if n and Data[n] and not name then
						name, part = n, q
					end
				end
				local info = name and Data[name]
				if info then
					for _, e in info do
						if e.part == part then
							local top = d
							while top.Parent and top.Parent ~= place do
								top = top.Parent
							end
							groups[top] = groups[top] or {}
							table.insert(groups[top], { name = name, info = e, part = d, at = Vector3.new(e.at[1], e.at[2], e.at[3]) })
						end
					end
				end
			end
		end
	end
	local best, most = nil, 0
	for top, list in groups do
		if #list > most then
			best, most = top, #list
		end
	end
	return best, best and groups[best]
end

local function finish(p, e)
	p.Name = e.part
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, false, false, false, true
	if e.glas then
		for _, x in p:GetChildren() do
			x:Destroy()
		end
		if p:IsA("MeshPart") then
			p.TextureID = ""
		end
		p.Material, p.Color, p.Transparency, p.CastShadow = Enum.Material.Glass, Color3.fromHex("bfe8ff"), 0.62, false
	elseif e.licht then
		for _, x in p:GetChildren() do
			x:Destroy()
		end
		if p:IsA("MeshPart") then
			p.TextureID = ""
		end
		p.Material, p.Color, p.CastShadow = Enum.Material.Neon, Color3.fromHex(e.licht), false
	end
end

-- Nur auf dem Server: einmal am Anfang
function M.prepare(): boolean
	local top, list = find()
	local ok = list ~= nil and #list >= 20
	local got = {}
	if ok then
		local turn, size = measure(list)
		for _, e in list do
			got[e.name] = got[e.name] or {}
			got[e.name][e.info.part] = { part = e.part, turn = turn:Inverse(), size = size }
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	for name, info in Data do
		local model = Instance.new("Model")
		model.Name = name
		for _, e in info do
			local g = got[name] and got[name][e.part]
			local p
			if g then
				p = g.part:Clone()
				p.Size = g.part.Size / g.size
				p.CFrame = CFrame.new(e.mid[1], e.mid[2], e.mid[3]) * g.turn * g.part.CFrame.Rotation
			else
				p = Instance.new("Part")
				p.Size = Vector3.new(math.max(e.size[1], 0.1), math.max(e.size[2], 0.1), math.max(e.size[3], 0.1))
				p.CFrame = CFrame.new(e.mid[1], e.mid[2], e.mid[3])
				p.Material = Enum.Material.SmoothPlastic
				p.Color = Color3.fromHex(BASIC[LOOK[name] or "signal"])
			end
			finish(p, e)
			p.Parent = model
		end
		model.WorldPivot = CFrame.new()
		model.Parent = folder
	end
	folder.Parent = RS
	if ok and top then
		top:Destroy() -- nur im laufenden Spiel, die Datei bleibt, wie sie ist
	end
	return ok
end

function M.get(name: string, scale: number?)
	local src = RS:WaitForChild(FOLDER):WaitForChild(name)
	local m = src:Clone()
	if scale and scale ~= 1 then
		m:ScaleTo(scale)
	end
	return m
end

-- Einfarbig machen (Kisteninhalt)
function M.tint(m, color, metal)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			for _, x in p:GetChildren() do
				x:Destroy()
			end
			if p:IsA("MeshPart") then
				p.TextureID = ""
			end
			p.Color = color
			p.Material = if metal then Enum.Material.Metal else Enum.Material.SmoothPlastic
		end
	end
end

-- An ein Koerperteil haengen. off = Lage des Modells, vom Koerperteil aus gesehen
function M.weld(m, to: BasePart, off: CFrame)
	m:PivotTo(to.CFrame * off)
	m:SetAttribute("Halt", off)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			local w = Instance.new("Weld")
			w.Name = "Halt"
			w.Part0, w.Part1 = to, p
			w.C0 = to.CFrame:ToObjectSpace(p.CFrame)
			w.Parent = p
			p.Anchored = false
		end
	end
end
function M.unweld(m, to: BasePart?)
	local off = m:GetAttribute("Halt")
	if off and to then -- unterwegs sind nur die Teile mitgekommen, der Bezugspunkt des Modells steht noch beim Einsteigen
		m.WorldPivot = to.CFrame * off
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			local w = p:FindFirstChild("Halt")
			if w then
				w:Destroy()
			end
		end
	end
end
return M
