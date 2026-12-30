-- Schreibt Anzeige und Welt als JSON, damit man sie ausserhalb von Roblox ansehen kann
local fs = require("@lune/fs")
local serde = require("@lune/serde")
return function(N, _)
	local S = { all = { ui = {}, world = {} } }
	local out = require("@lune/process").args[1]
	local function hex(c) return "#" .. c:ToHex() end
	function S.ui(name)
		if not out then return end
		local function node(o)
			local d = N.D[o].props
			local e: any = { c = o.ClassName, k = {} }
			if not o:IsA("GuiObject") then return nil end
			if d.Visible == false then return nil end
			local R = require("@lune/roblox")
			local p, s, a = d.Position or R.UDim2.new(), d.Size or R.UDim2.new(), d.AnchorPoint or R.Vector2.new()
			e.p = { p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset }; e.s = { s.X.Scale, s.X.Offset, s.Y.Scale, s.Y.Offset }; e.a = { a.X, a.Y }
			e.bg = if d.BackgroundColor3 then hex(d.BackgroundColor3) else '#a3a2a5'; e.bt = d.BackgroundTransparency or 0; e.z = d.ZIndex or 1; e.r = d.Rotation or 0
			if o.ClassName:find("Text") then e.t = o.Text; e.ts = d.TextSize or 14; e.tc = if d.TextColor3 then hex(d.TextColor3) else '#000000'; e.al = if d.TextXAlignment then d.TextXAlignment.Name else 'Center'; e.tr = d.TextTransparency; e.b = d.Font and d.Font.Name:find("Bold") ~= nil; e.auto = d.AutomaticSize ~= nil and d.AutomaticSize.Name == "X" end
			for _, c in o:GetChildren() do
				if c.ClassName == "UICorner" then e.rad = c.CornerRadius.Offset elseif c.ClassName == "UIStroke" then e.st = { hex(c.Color), c.Thickness } elseif c.ClassName == "UITextSizeConstraint" then e.max = c.MaxTextSize elseif c.ClassName == "UIListLayout" then e.list = true
				elseif c.ClassName == "Model" then e.model = true else local n = node(c); if n then table.insert(e.k, n) end end
			end
			return e
		end
		local list = {}
		local g = N.D[N.players].props.LocalPlayer.PlayerGui.StealTheEarth.Flaeche
		for _, c in g:GetChildren() do local n = node(c); if n then table.insert(list, n) end end
		local vs = N.workspace.CurrentCamera.ViewportSize; S.all.ui[name] = { w = vs.X, h = vs.Y, k = g:FindFirstChildOfClass("UIScale").Scale, list = list }
	end
	function S.world(name, stage)
		if not out then return end
		local parts = {}
		for _, o in N.workspace:GetDescendants() do
			if o:IsA("BasePart") and o.ClassName ~= "Terrain" and (N.D[o].props.Transparency or 0) < 0.95 and o.CFrame.Position.Y > -4000 then
				local cf = { o.CFrame:GetComponents() }
				local up = o.Parent
				local model, scale = nil, nil
				if o.ClassName == "MeshPart" then model = N.D[o].src end
				table.insert(parts, { cf = cf, s = { o.Size.X, o.Size.Y, o.Size.Z }, col = if N.D[o].props.Color then o.Color:ToHex() else 'a3a2a5', m = if N.D[o].props.Material then o.Material.Name else 'Plastic', t = N.D[o].props.Transparency, mesh = model, tint = N.D[o].props.TextureID == "", shape = if o.ClassName == "Part" and N.D[o].props.Shape then o.Shape.Name else nil })
			end
		end
		local h = {}; if not stage then for k, v in N.height do h[k] = v end end
		local cam = N.workspace.CurrentCamera
		S.all.world[name] = { parts = parts, height = h, cam = { cam.CFrame:GetComponents() } }
	end
	function S.done() if out then fs.writeFile(out, serde.encode("json", S.all)) end end
	return S
end
