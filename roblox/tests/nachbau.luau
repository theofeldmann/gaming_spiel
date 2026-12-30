-- Kleiner Nachbau von Roblox, damit Server und Spieler-Skripte ohne Studio laufen.
-- Eigenschaften werden an echten Roblox-Klassen geprueft (Name und Typ).
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local N = { now = 0, warnings = {}, unknown = {}, errors = {} }
local D = {}
local MT = {}
local isProxy = function(v) return type(v) == "table" and getmetatable(v) == MT end
-- ---- Zeit ----
local queue = {}
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		table.insert(N.errors, tostring(err) .. "\n" .. debug.traceback(co))
	end
end
local task = {}
function task.spawn(f, ...) local co = if type(f) == "thread" then f else coroutine.create(f); resume(co, ...); return co end
function task.defer(f, ...) return task.delay(0, f, ...) end
function task.delay(t, f, ...) local co = coroutine.create(f); table.insert(queue, { at = N.now + (t or 0), co = co, args = { ... } }); return co end
function task.wait(t) local s = N.now; table.insert(queue, { at = N.now + math.max(t or 0, 1 / 60), co = coroutine.running(), args = {} }); coroutine.yield(); return N.now - s end
function task.cancel() end
N.task = task
-- ---- Signale ----
local function signal()
	local s = { list = {} }
	function s:Connect(f) local c = { f = f, Connected = true }; function c:Disconnect() c.f = nil end; table.insert(s.list, c); return c end
	s.Once = s.Connect
	function s:Fire(...) for _, c in table.clone(s.list) do if c.f then task.spawn(c.f, ...) end end end
	function s:Wait() local co = coroutine.running(); s:Connect(function(...) if co then local k = co; co = nil; resume(k, ...) end end); return coroutine.yield() end
	return s
end
local SIGNALS = { Died = 1, Event = 1,}
for k in string.gmatch("PromptTriggered Triggered Activated MouseButton1Down MouseEnter MouseLeave SelectionGained InputBegan InputEnded InputChanged Destroying PlayerAdded PlayerRemoving CharacterAdded CharacterRemoving Heartbeat RenderStepped OnServerEvent OnClientEvent PromptGamePassPurchaseFinished TeleportInitFailed TouchTapInWorld TouchStarted TouchMoved TouchEnded TouchPan TouchPinch ChildAdded", "%S+") do SIGNALS[k] = true end
-- Diese gibt es in Roblox wirklich, nur nicht in der Datei-Beschreibung (von Hand mit der API verglichen)
local EXTRA = { AssemblyLinearVelocity = true, ViewportSize = true, FloorMaterial = true, LocalPlayer = true, Character = true, UserId = true, LocaleId = true, TouchEnabled = true, MouseEnabled = true, ScreenOrientation = true, KeyboardEnabled = true, CurrentCamera = true, Terrain = true, WorldPivot = true, Position = true, Jump = true, C0 = false, CanvasPosition = true, Orientation = true, PrivateServerId = true, PrivateServerOwnerId = true, PlaceId = true, ProcessReceipt = true }
local M = {}
N.M = M
local function rec(o) return D[o] end
local new
local function put(class, name) local o = new(class); D[o].props.Name = name or class; return o end
local function isA(class, want)
	if class == want or want == "Instance" then return true end
	local fam = { BasePart = { Part = 1, MeshPart = 1, SpawnLocation = 1, Terrain = 1 }, GuiObject = { Frame = 1, TextLabel = 1, TextButton = 1, ScrollingFrame = 1, ViewportFrame = 1, ImageLabel = 1 }, GuiButton = { TextButton = 1 } }
	return fam[want] ~= nil and fam[want][class] ~= nil
end
function new(class)
	local ok, real = pcall(function() return roblox.Instance.new(class) end)
	if not ok then error("Klasse gibt es nicht: " .. class .. " " .. tostring(real), 3) end
	local o = setmetatable({}, MT)
	D[o] = { class = class, real = real, props = { Name = class }, kids = {}, attrs = {}, sig = {}, tags = {} }
	if class == "Model" then D[o].props.WorldPivot = roblox.CFrame.new() end
	if class == "Humanoid" then D[o].props.FloorMaterial = roblox.Enum.Material.Grass; D[o].props.HipHeight = 2; D[o].props.Health = 100; D[o].props.Jump = false end
	return o
end
N.new = new
MT.__index = function(o, k)
	local d = D[o]
	if M[k] then return M[k] end
	if SIGNALS[k] then d.sig[k] = d.sig[k] or signal(); return d.sig[k] end
	if k == "ClassName" then return d.class elseif k == "Parent" then return d.parent end
	if d.props[k] ~= nil then return d.props[k] end
	for _, c in d.kids do if D[c].props.Name == k then return c end end
	if k == "AbsoluteSize" then -- Flaeche unter der Leiste von Roblox
		local v = N.workspace and D[N.workspace].props.CurrentCamera; v = v and D[v].props.ViewportSize or roblox.Vector2.new(1280, 720)
		return roblox.Vector2.new(v.X, v.Y - 58)
	end
	if EXTRA[k] then
		if k == "AssemblyLinearVelocity" then return roblox.Vector3.zero end
		if k == "Position" and isA(d.class, "BasePart") then return M.cf(o).Position end
		return nil
	end
	local ok, v = pcall(function() return d.real[k] end)
	if not ok then
		N.unknown[d.class .. "." .. tostring(k)] = true
		error(tostring(k) .. " ist kein Teil von " .. d.class .. " \"" .. tostring(d.props.Name) .. "\"", 2)
	end
	return v
end
MT.__newindex = function(o, k, v)
	local d = D[o]
	if d.dead then error("Gesetzt an zerstoertem Objekt " .. d.props.Name .. "." .. k, 2) end
	if k == "Parent" then
		if d.parent then local i = table.find(D[d.parent].kids, o); if i then table.remove(D[d.parent].kids, i) end end
		d.parent = v
		if v then if D[v].dead then error("Elternteil zerstoert", 2) end; table.insert(D[v].kids, o) end
		return
	end
	if k == "CFrame" and isA(d.class, "BasePart") then
		if v ~= v then error("CFrame ungueltig", 2) end
	end
	if k == "Position" and isA(d.class, "BasePart") then
		d.props.CFrame = roblox.CFrame.new(v) * (M.cf(o) - M.cf(o).Position); return
	end
	if not isProxy(v) and v ~= nil and not EXTRA[k] then
		local ok, err = pcall(function() d.real[k] = v end)
		if not ok then
			N.unknown[d.class .. "." .. tostring(k) .. " = " .. typeof(v)] = tostring(err)
			error("Setzen geht nicht: " .. d.class .. "." .. tostring(k) .. " = " .. tostring(v) .. " (" .. typeof(v) .. ")", 2)
		end
	end
	d.props[k] = v
	local s = d.sig["#" .. k]
	if s then s:Fire() end
end
MT.__tostring = function(o) return D[o].props.Name end
function M.cf(o) return D[o].props.CFrame or roblox.CFrame.new() end
function M:IsA(c) return isA(D[self].class, c) end
function M:GetChildren() return table.clone(D[self].kids) end
function M:GetDescendants() local out = {}; local function w(o) for _, c in D[o].kids do table.insert(out, c); w(c) end end; w(self); return out end
function M:ClearAllChildren() for _, c in table.clone(D[self].kids) do c:Destroy() end end
function M:FindFirstChild(n) for _, c in D[self].kids do if D[c].props.Name == n then return c end end; return nil end
function M:FindFirstChildOfClass(n) for _, c in D[self].kids do if D[c].class == n then return c end end; return nil end
function M:FindFirstChildWhichIsA(n) for _, c in D[self].kids do if isA(D[c].class, n) then return c end end; return nil end
function M:WaitForChild(n) local t = 0; while true do local c = self:FindFirstChild(n); if c then return c end; if t == 0 and N.log then print("warte auf " .. n .. " in " .. D[self].props.Name) end; t += task.wait(0.1); if t > 10 then error("WaitForChild ewig: " .. n, 2) end end end
function M:Destroy() local d = D[self]; if d.dead then return end; if d.sig.Destroying then d.sig.Destroying:Fire() end; for _, c in table.clone(d.kids) do c:Destroy() end; self.Parent = nil; d.dead = true end
function M:Clone()
	local d = D[self]; local o = new(d.class); D[o].src = d.src
	for k, v in d.props do D[o].props[k] = v end
	for k, v in d.attrs do D[o].attrs[k] = v end
	for _, c in d.kids do c:Clone().Parent = o end
	return o
end
function M:SetAttribute(k, v) local d = D[self]; if isProxy(v) or type(v) == "table" then error("Attribut-Typ", 2) end; d.attrs[k] = v; local s = d.sig["@" .. k]; if s then s:Fire() end end
function M:GetAttribute(k) return D[self].attrs[k] end
function M:GetAttributeChangedSignal(k) local d = D[self]; d.sig["@" .. k] = d.sig["@" .. k] or signal(); return d.sig["@" .. k] end
function M:GetPropertyChangedSignal(k) local d = D[self]; local _ = self[k]; d.sig["#" .. k] = d.sig["#" .. k] or signal(); return d.sig["#" .. k] end
function M:PivotTo(cf)
	local d = D[self]
	if d.class ~= "Model" then d.props.CFrame = cf; return end
	local root = d.props.PrimaryPart
	local old = if root then M.cf(root) else d.props.WorldPivot
	local rel = cf * old:Inverse()
	for _, p in self:GetDescendants() do if isA(D[p].class, "BasePart") then D[p].props.CFrame = rel * M.cf(p) elseif D[p].class == "Model" then D[p].props.WorldPivot = rel * D[p].props.WorldPivot end end
	d.props.WorldPivot = cf
end
function M:GetPivot() local d = D[self]; if d.class ~= "Model" then return M.cf(self) end; return if d.props.PrimaryPart then M.cf(d.props.PrimaryPart) else d.props.WorldPivot end
function M:ScaleTo(k)
	local d = D[self]; assert(d.class == "Model" and k > 0); local f = k / (d.scale or 1); d.scale = k
	for _, p in self:GetDescendants() do if isA(D[p].class, "BasePart") then local r = d.props.WorldPivot:ToObjectSpace(M.cf(p)); D[p].props.CFrame = d.props.WorldPivot * (r - r.Position + r.Position * f); D[p].props.Size = p.Size * f end end
end
function M:GetBoundingBox()
	local lo, hi = roblox.Vector3.new(1e9, 1e9, 1e9), roblox.Vector3.new(-1e9, -1e9, -1e9)
	for _, p in self:GetDescendants() do if isA(D[p].class, "BasePart") then local c, s = M.cf(p).Position, p.Size / 2; lo = lo:Min(c - s); hi = hi:Max(c + s) end end
	return roblox.CFrame.new((lo + hi) / 2), hi - lo
end
function M:Play() N.sounds = (N.sounds or 0) + 1 end
function M:Emit() end
function M:BulkMoveTo(a, b) assert(#a == #b, "BulkMoveTo"); for i, p in a do assert(not D[p].dead, "BulkMoveTo mit zerstoertem Teil"); D[p].props.CFrame = b[i] end end
function M:Create(o, _, goal) local t = {}; function t:Play() if not D[o].dead then for k, v in goal do o[k] = v end end end; return t end
function M:BindAction() end
function M:BindActionAtPriority(_, f) assert(type(f) == "function") end
function M:UnbindAction() end
function M:GetMouseLocation() return N.mouse end
function M:GetGuiObjectsAtPosition() return {} end
function M:IsKeyDown(k) return N.keys[k.Name] == true end
function M:GetFocusedTextBox() return nil end
function M:SetCoreGuiEnabled(k, v) assert(typeof(k) == 'EnumItem' and type(v) == 'boolean') end
function M:GetGuiInset() return roblox.Vector2.new(0, 58), roblox.Vector2.new(0, 0) end
function M:IsStudio() return N.studio end
function M:GetPlayers() local out = {}; for _, c in D[self].kids do table.insert(out, c) end; return out end
function M:BindToClose(f) N.close = f end
-- Kamera: Blick wie eingestellt, 1280 x 720
function M:ViewportPointToRay(x, y)
	local v = self.ViewportSize; local cf = M.cf(self); local t = math.tan(math.rad(35))
	local dir = roblox.Vector3.new((x / v.X * 2 - 1) * t * v.X / v.Y, (1 - y / v.Y * 2) * t, -1).Unit
	return { Origin = cf.Position, Direction = cf:VectorToWorldSpace(dir) }
end
-- Terrain: Hoehe je 4x4-Feld
N.height = {}
local function mat_air(m) return m.Name == "Air" end
function M:SetMaterialColor(m, c) assert(typeof(c) == "Color3" and typeof(m) == "EnumItem") end
function M:FillBall(p, r, m) assert(r > 0 and typeof(m) == "EnumItem" and p and r < 330)
	for x = math.floor((p.X - r) / 4), math.floor((p.X + r) / 4) do for z = math.floor((p.Z - r) / 4), math.floor((p.Z + r) / 4) do
		local q = r * r - (x * 4 + 2 - p.X) ^ 2 - (z * 4 + 2 - p.Z) ^ 2
		if q > 0 then local h, key = p.Y + math.sqrt(q), x .. "," .. z; if mat_air(m) then if N.height[key] and N.height[key] <= h + 1 then N.height[key] = nil end else N.height[key] = math.max(N.height[key] or -1e9, h) end end
	end end
end
function M:FillBlock(cf, size, mat)
	local lo, hi = cf.Position - size / 2, cf.Position + size / 2
	for x = math.floor(lo.X / 4), math.ceil(hi.X / 4) - 1 do for z = math.floor(lo.Z / 4), math.ceil(hi.Z / 4) - 1 do N.height[x .. "," .. z] = if mat.Name == "Air" then nil else hi.Y end end
end
function M:WriteVoxels(r, res, m, o)
	assert(res == 4)
	local s, p = r.Size, r.CFrame.Position - r.Size / 2
	assert(#m == s.X / 4 and #o == #m and #m[1] == s.Y / 4 and #m[1][1] == s.Z / 4, "WriteVoxels: Groesse passt nicht")
	for ix, col in o do for iz = 1, #col[1] do
		local top = p.Y
		for iy = 1, #col do local v = col[iy][iz]; assert(v >= 0 and v <= 1); assert(typeof(m[ix][iy][iz]) == "EnumItem"); if v > 0 then top = p.Y + (iy - 1 + v) * 4 end end
		N.height[(p.X / 4 + ix - 1) .. "," .. (p.Z / 4 + iz - 1)] = top
	end end
	N.writes = (N.writes or 0) + 1
end
function M:Raycast(from, dir, params)
	local n = math.ceil(dir.Magnitude / 0.5)
	local boxes = {}
	if params.FilterType.Name == "Exclude" and N.ores then for _, p in N.ores:GetDescendants() do if p:GetAttribute("Ader") then table.insert(boxes, p) end end end
	for i = 0, n do
		local p = from + dir * (i / n)
		for _, b in boxes do local q = p - b.Position; if math.abs(q.X) < b.Size.X / 2 and math.abs(q.Y) < b.Size.Y / 2 and math.abs(q.Z) < b.Size.Z / 2 then return { Position = p, Normal = roblox.Vector3.yAxis, Instance = b } end end
		local h = N.height[math.floor(p.X / 4) .. "," .. math.floor(p.Z / 4)]
		if h and p.Y <= h and p.Y > -700 then return { Position = p, Normal = roblox.Vector3.yAxis, Instance = N.workspace.Terrain } end
	end
	return nil
end
-- Netz: Tabellen werden wie in Roblox kopiert, gemischte oder lueckige Tabellen sind verboten
local function copy(v, where)
	if type(v) ~= "table" or isProxy(v) then
		assert(type(v) ~= "function" and type(v) ~= "thread", "nicht verschickbar"); if v ~= v then error("NaN verschickt: " .. where) end
		return v
	end
	local num, str, max, out = 0, 0, 0, {}
	for k, x in v do
		if type(k) == "number" then num += 1; max = math.max(max, k) elseif type(k) == "string" then str += 1 else error("Schluessel-Typ " .. where) end
		out[k] = copy(x, where .. "." .. tostring(k))
	end
	if (num > 0 and str > 0) or (num > 0 and max ~= num) then error("Tabelle geht so nicht durchs Netz oder in den Speicher: " .. where) end
	return out
end
N.sent = 0
function M:FireAllClients(what, ...) for _, p in N.players:GetPlayers() do self:FireClient(p, what, ...) end end
function M:FireClient(p, ...) N.sent += 1; local c = N.clients[p]; local a = table.pack(...); for i = 1, a.n do a[i] = copy(a[i], tostring(a[1])) end; if c then if c.ready then c.signal:Fire(table.unpack(a, 1, a.n)) else table.insert(c.wait, a) end end end
function M:FireServer(...) local a = table.pack(...); for i = 1, a.n do a[i] = copy(a[i], "FireServer") end; N.net.OnServerEvent:Fire(N.active, table.unpack(a, 1, a.n)) end
-- Datenspeicher
N.disk = {}
function M:GetDataStore() if N.noStore then error("kein Zugriff") end
	return { GetAsync = function(_, k) if N.storeFail then error("Ausfall") end; return N.disk[k] and copy(N.disk[k], "Speicher") end, UpdateAsync = function(_, k, f) if N.storeFail then error("Ausfall") end; local v = f(N.disk[k] and copy(N.disk[k], "Speicher")); N.disk[k] = copy(v, "Speicher"); N.saves = (N.saves or 0) + 1 end }
end
N.ordered = {}
function M:GetOrderedDataStore(n) if N.noStore then error("kein Zugriff") end; N.ordered[n] = N.ordered[n] or {}; local t = N.ordered[n]
	return { UpdateAsync = function(_, k, f) assert(type(k) == "string"); t[k] = f(t[k]); assert(t[k] % 1 == 0) end, GetSortedAsync = function(_, up, n2) return { GetCurrentPage = function() local l = {}; for k, v in t do table.insert(l, { key = k, value = v }) end; table.sort(l, function(a, b) return if up then a.value < b.value else a.value > b.value end); return l end } end }
end
N.maps, N.teleports = {}, {}
function M:GetHashMap(n) N.maps[n] = N.maps[n] or {}; local t = N.maps[n]; return { SetAsync = function(_, k, v, exp) assert(exp <= 3888000); t[k] = copy(v, "Runden") end, GetAsync = function(_, k) return t[k] end } end
function M:ReserveServerAsync(id) assert(id == 77); return "code", "srv-1" end
function M:SetTeleportData(v) D[self].data = copy(v, "Teleport") end
function M:TeleportAsync(id, list, o) table.insert(N.teleports, { id = id, list = list, code = o and D[o].props.ReservedServerAccessCode, data = o and D[o].data }) end
function M:GetJoinData() return {} end
function M:UserOwnsGamePassAsync() return false end
function M:GetPlayerByUserId(id) for _, p in N.players:GetPlayers() do if D[p].props.UserId == id then return p end end end
function M:GetNameFromUserIdAsync(id) return "Spieler" .. id end
-- ---- Welt aufbauen ----
local services = {}
local game_ = put("DataModel" == "" and "" or "Folder", "Game")
N.game = game_; D[game_].props.PrivateServerId = ""; D[game_].props.PrivateServerOwnerId = 0; D[game_].props.PlaceId = 77
local function service(n, class) local o = put(class or "Folder", n); services[n] = o; o.Parent = game_; return o end
N.workspace = service("Workspace", "Workspace")
local ter = put("Terrain", "Terrain"); ter.Parent = N.workspace; D[N.workspace].props.Terrain = ter
N.players = service("Players"); N.rs = service("ReplicatedStorage")
for _, n in { "ServerStorage", "RunService", "DataStoreService", "TweenService", "UserInputService", "ContextActionService", "SoundService", "GuiService", "StarterGui", "TextChatService", "MemoryStoreService", "TeleportService", "MarketplaceService", "ProximityPromptService" } do service(n) end
service("Lighting", "Lighting"); D[services.UserInputService].props.TouchEnabled = false; D[services.UserInputService].props.MouseEnabled = true; D[services.UserInputService].props.KeyboardEnabled = true
function M:GetService(n) return services[n] or error("Dienst fehlt im Nachbau: " .. n) end
N.services = services
N.keys, N.mouse, N.studio, N.clients = {}, roblox.Vector2.new(640, 360), false, {}
local shared_ = put("Folder", "Shared"); shared_.Parent = N.rs
local files, texts = {}, {}
for _, d in { 'src/shared', 'src/server', 'src/client' } do for _, f in fs.readDir(d) do texts[d .. '/' .. f] = fs.readFile(d .. '/' .. f) end end -- vorher lesen: Lesen darf mitten im Spiel nicht warten
for _, f in fs.readDir("src/shared") do local o = put("ModuleScript", (f:gsub("%.luau$", ""))); o.Parent = shared_; files[o] = "src/shared/" .. f end
local libs = { "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2", "Enum", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "NumberRange", "Region3" }
local CF = setmetatable({ lookAlong = roblox.CFrame.lookAlong or function(p, d) return roblox.CFrame.lookAt(p, p + d) end, fromRotationBetweenVectors = function() return roblox.CFrame.new() end, lookAt = function(a, b) assert((a - b).Magnitude > 1e-4, "lookAt auf sich selbst"); return roblox.CFrame.lookAt(a, b) end }, { __index = roblox.CFrame })
local typeof_ = function(v) return if isProxy(v) then "Instance" else typeof(v) end
local function runtime(side)
	local env, cache = {}, {}
	for _, l in libs do env[l] = roblox[l] end
	env.CFrame = CF
	env.Instance = { new = function(c, p) local o = new(c); if p then o.Parent = p end; return o end }
	env.game, env.workspace, env.task, env.typeof = game_, N.workspace, task, typeof_
	env.warn = function(...) table.insert(N.warnings, table.concat({ ... }, " ")) end
	env.os = setmetatable({ clock = function() return N.now end }, { __index = os })
	env.TweenInfo = { new = function() return {} end }
	env.RaycastParams = { new = function() return {} end }
	env.Random = { new = function(s) local x = s or 1; local r = {}; function r:NextNumber(a, b) x = (x * 48271) % 2147483647; local v = x / 2147483647; return if a then a + (b - a) * v else v end; function r:NextInteger(a, b) return math.floor(self:NextNumber() * (b - a + 1)) + a end; return r end }
	local function load(o, path)
		if cache[path] then return cache[path].v end
		env.script = nil
		local e = table.clone(env); e.script = o
		e.require = function(what)
			if type(what) == "string" then return load(nil, "src/shared/" .. what:gsub("^%./", "") .. ".luau") end
			return load(what, files[what] or error("unbekanntes Modul"))
		end
		local fn = luau.load(texts[path], { debugName = path, environment = e, injectGlobals = true })
		cache[path] = { v = nil }
		cache[path].v = fn()
		return cache[path].v
	end
	return load, env
end
N.runtime = runtime
function N.script(dir, main)
	local o = put("Script", "Spiel")
	for _, f in fs.readDir(dir) do if not f:match("^init%.") then local m = put("ModuleScript", (f:gsub("%.luau$", ""))); m.Parent = o; files[m] = dir .. "/" .. f end end
	return o, dir .. "/" .. main
end
function N.step(dt, frames)
	for _ = 1, frames or 1 do
		N.now += dt
		local due = {}
		for i = #queue, 1, -1 do if queue[i].at <= N.now then table.insert(due, 1, table.remove(queue, i)) end end
		for _, q in due do resume(q.co, table.unpack(q.args)) end
		services.RunService.Heartbeat:Fire(dt)
		services.RunService.RenderStepped:Fire(dt)
	end
end
N.D = D
return N
