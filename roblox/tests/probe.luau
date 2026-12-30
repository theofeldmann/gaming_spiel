-- Spielt das ganze Spiel im Nachbau einmal durch: lune run tests/probe
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local N = require("./nachbau")
local V, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local good, bad = 0, 0
local function ok(what, v) if v then good += 1 else bad += 1; print("FEHLER: " .. what) end end
local function quiet(where)
	for _, e in N.errors do bad += 1; print("ABSTURZ (" .. where .. "): " .. e:sub(1, 330)) end
	for _, w in N.warnings do bad += 1; print("WARNUNG (" .. where .. "): " .. w:sub(1, 500)) end
	table.clear(N.errors); table.clear(N.warnings)
end
local Data = require("../src/shared/ModelData")
-- 1. so tun, als waeren die Modelle importiert worden: gedreht, vergroessert, verschoben
local imp = N.new("Model"); imp.Name = "Import"; imp.Parent = N.workspace
local R, K = CFrame.new(13, 5, -40) * CFrame.Angles(0, math.pi / 2, 0), 2.5
for name, parts in Data do for _, e in parts do
	local p = N.new("MeshPart"); p.Name = name .. "__" .. e.part; N.D[p].src = p.Name; p.Size = V.new(e.size[1], e.size[2], e.size[3]) * K; p.CFrame = R * CFrame.new(V.new(e.at[1], e.at[2], e.at[3]) * K); if #name % 2 == 0 then local box = N.new('Model'); box.Name = p.Name; box.Parent = imp; p.Name = if #name % 4 == 0 then p.Name .. '_Node' else 'Primitive'; p.Parent = box else p.Parent = imp end
	local s = N.new("SurfaceAppearance"); s.Parent = p
end end
-- 2. Server
N.studio = true
local loadS = N.runtime("server")
local sMain, sPath = N.script("src/server", "init.server.luau")
local GS = loadS(nil, "src/shared/Game.luau")
local g; local old, oldLoad = GS.new, GS.load
GS.new = function(...) g = old(...); return g end
GS.load = function(s) local r = oldLoad(s); g = r; return r end
loadS(sMain, sPath); N.net = N.rs.Netz; quiet("Serverstart")
ok("Modelle erkannt", N.workspace:GetAttribute("Modelle") == true)
for _, n in { "bagger", "trenner" == "" or "aufteiler", "dieb" } do for _, e in Data[n] do
	local p = N.rs.FertigeModelle[n][e.part]
	ok("Modell gerade: " .. n .. "." .. e.part, (p.Position - V.new(e.mid[1], e.mid[2], e.mid[3])).Magnitude < 0.05 and (p.Size - V.new(e.size[1], e.size[2], e.size[3])).Magnitude < 0.05 and (p.CFrame:VectorToWorldSpace(V.xAxis) - V.xAxis).Magnitude < 0.01)
end end
-- 3. Spieler
local function join(id, name)
	local p = N.new("Player"); p.Name = name; N.D[p].props.UserId = id; N.D[p].props.LocaleId = "de-de"
	N.new("PlayerGui").Parent = p
	local ch = N.new("Model"); ch.Name = name
	local function part(n, s) local x = N.new("Part"); x.Name = n; x.Size = s; x.CFrame = CFrame.new(24, 5, 0); x.Parent = ch; return x end
	local root = part("HumanoidRootPart", V.new(2, 2, 1)); part("UpperTorso", V.new(2, 2, 1)); part("RightHand", V.new(1, 1, 1)); local arm = part("RightUpperArm", V.new(1, 1, 1))
	local a = N.new("Attachment"); a.Name = "RightGripAttachment"; a.Parent = ch.RightHand
	local j = N.new("Motor6D"); j.Name = "RightShoulder"; j.Parent = arm
	N.new("Humanoid").Parent = ch; ch.PrimaryPart = root; ch.Parent = N.workspace
	N.D[p].props.Character = ch; p.Parent = N.players
	N.clients[p] = { wait = {}, signal = N.net.OnClientEvent }
	N.players.PlayerAdded:Fire(p)
	return p
end
N.ores = nil
local me = join(1, "Eins")
N.step(1 / 30, 3)
local cam = N.new("Camera"); cam.Parent = N.workspace; N.D[N.workspace].props.CurrentCamera = cam; N.D[cam].props.ViewportSize = roblox.Vector2.new(1280, 720)
if require("@lune/process").args[2] == "handy" then -- Bilder in Handygroesse: probe BILDER.json handy
	N.D[cam].props.ViewportSize = roblox.Vector2.new(844, 390); local u = N.D[N.game:GetService("UserInputService")].props; u.TouchEnabled = true; u.MouseEnabled = false
end
N.D[N.players].props.LocalPlayer = me; N.active = me
N.log = true; local loadC = N.runtime("client")
local cMain, cPath = N.script("src/client", "init.client.luau")
N.task.spawn(function() loadC(cMain, cPath) end); N.step(1 / 30, 5); quiet("Spielerstart")
ok("Ordner fuer Adern", N.workspace:FindFirstChild("Adern"))
local c = N.clients[me]; c.ready = true
for _, a in c.wait do c.signal:Fire(table.unpack(a, 1, a.n)) end; c.wait = {}
local Input = N.services.UserInputService
local U, X, B, Bau, Story = loadC(cMain.Ui, "src/client/Ui.luau"), loadC(nil, "src/shared/Texts.luau"), loadC(cMain.Bild, "src/client/Bild.luau"), loadC(cMain.Bau, "src/client/Bau.luau"), loadC(cMain.Story, "src/client/Story.luau")
local C = loadC(nil, "src/shared/Config.luau")
local INSET = N.game:GetService("GuiService"):GetGuiInset().Y
local shot = require("./foto")(N, Data)
local function key(k) Input.InputBegan:Fire({ KeyCode = Enum.KeyCode[k], UserInputType = Enum.UserInputType.Keyboard }, false) end
local HANDY = require("@lune/process").args[2] == "handy"; local VP = cam.ViewportSize; local finger
local function mouse(down)
	if not HANDY then (if down then Input.InputBegan else Input.InputEnded):Fire({ UserInputType = Enum.UserInputType.MouseButton1, KeyCode = {} }, false); return end
	if down then finger = { UserInputType = Enum.UserInputType.Touch, KeyCode = {}, Position = roblox.Vector3.new(0, 0, 0) } end -- wie ein Daumen: Knopf beim Graben, Bildschirm beim Bauen
	if Bau.on then
		if N.mouse then finger.Position = roblox.Vector3.new(N.mouse.X, N.mouse.Y, 0) - roblox.Vector3.new(0, INSET, 0) end
		if down then Input.TouchStarted:Fire(finger, false) else Input.TouchEnded:Fire(finger, false); if not Bau.drags() then Input.TouchTapInWorld:Fire(roblox.Vector2.new(finger.Position.X, finger.Position.Y), false) end; finger = nil end
	else (if down then U.pad.InputBegan else Input.InputEnded):Fire(finger, false) end
end
local function run(sec) N.step(1 / 30, math.floor(sec * 30)) end
local function find(text, root, pat) for _, o in (root or U.gui):GetDescendants() do if (o.ClassName == "TextButton" or o.ClassName == "TextLabel") and (if pat then string.find(o.Text, text) else o.Text == text) then return o end end end
local function press(text) local b = find(text); ok("Knopf da: " .. text, b); if b then b.Activated:Fire() end; run(0.6) end
-- Lobby
local function ready() local q = N.clients[me]; q.ready = true; for _, a in q.wait do q.signal:Fire(table.unpack(a, 1, a.n)) end; q.wait = {} end
local ch = me.Character; local root = ch.HumanoidRootPart
local MID = V.new(table.unpack(C.SPOT.lobby))
local function use(text) local best, far = nil, 1e9; for p in B.prompts do local d = (p.Parent.Position - root.Position).Magnitude; if p.ActionText == X.t(text) and p.Enabled and d < p.MaxActivationDistance + 6 and d < far then best, far = p, d end end; if best then best.Triggered:Fire() end; run(0.5); return best ~= nil end
local function P(x, z, up) return V.new(x, (if x < 0 then GS.top(g.side, x, z) else 0) + (up or 4), z) end -- Ort ueber dem Boden
local function start(who, new) -- auf den Startplatz und los
	local r = me.Character.HumanoidRootPart; me.Character:PivotTo(CFrame.new(MID + V.new(-40.5, 4, 5.5))); run(0.6)
	ok("Startfenster", find(X.t("l_diff"))); return function(text) local b = find(text); ok("Knopf da: " .. text, b); if b then b.Activated:Fire() end; run(3) end
end
run(1); ok("in der Lobby", (root.Position - MID).Magnitude < 60 and U.inLobby and g == nil); ok("Lobby-Anzeige", find(X.t("lobby_head"))); shot.ui("lobby"); cam.CFrame = CFrame.lookAt(MID + V.new(0, 30, 78), MID + V.new(0, 8, -10)); shot.world("lobby", true)
for _, d in C.DIFF do ok("Rangliste " .. d.id, find(X.t("rang_leer"), N.workspace.Welt["Rang_" .. d.id])) end
ch:PivotTo(CFrame.new(MID + V.new(-42, 4, 30))); ok("Truhe", use("e_daily")); shot.ui("belohnung"); press(X.t("tag_hol")); ok("abgeholt", find(X.t("tag_morgen"))); ok("liegt im Postfach", N.disk.p1 and N.disk.p1.post and N.disk.p1.post.tag1 == 1); N.net:FireServer("taeglich"); run(0.5); ok("nur einmal am Tag", N.disk.p1.post.tag1 == 1)
ch:PivotTo(CFrame.new(MID + V.new(42, 4, 30))); ok("Robux-Shop", use("e_robux")); shot.ui("robux"); N.net:FireServer("testkauf", "k_geld1"); N.net:FireServer("testkauf", "p_doppelt"); run(0.5); ok("Kauf im Postfach", N.disk.p1.post.k_geld1 == 1); U.close(); quiet("Lobby")
for _, bad_ in { { "graben", V.new(0, 0, 0) }, { "platz_wahl", 5, "x" }, { "platz_start" }, { "kaufen", "sack" }, { "neu" }, { "lobby" } } do N.net:FireServer(table.unpack(bad_)) end; run(0.3); quiet("Lobby ohne Spiel")
local go = start(me); shot.ui("startplatz"); ok("kein Weiterspielen", not find("Weiterspielen")); N.net:FireServer("platz_wahl", "sehrschwer", 2); run(0.3); ok("Wahl kommt an", find(X.t("l_size"))); N.net:FireServer("platz_wahl", "sehrschwer", 1); run(0.3); go(X.t("l_go")); quiet("Start")
ok("Spiel laeuft", g and g.diff == "sehrschwer" and not U.inLobby); ok("Startgeld, Geschenk und Kauf", g.money >= 3000 + 250 + 1000); ok("Postfach leer", not N.disk.p1.post); ok("Pass wirkt", g.double and g.paid); ok("Erde fuer einen", g.side == C.SIDE[1]); ok("steht an der Basis", (root.Position - V.new(24, 5, 0)).Magnitude < 4)
g.diff = "mittel"; g.money = 0; g.double = false
-- Geschichte
run(1); N.ores = N.workspace.Adern; ok("Geschichte laeuft", Story.on)
for i = 1, 8 do run(1.6); ok("Szene " .. i, find(X.t("i" .. i))); shot.world("szene" .. i, true); Story.next(); run(0.1) end
run(0.5); ok("Geschichte zu Ende", not Story.on and U.hud.Visible); quiet("Geschichte")
-- Anzeige
ok("Prozent", find("100,0 %") ~= nil); ok("Knoepfe rechts", find("Upgrades") and find("Skilltree") and find("Belohnung") and find("Shop")); ok("Uhr laeuft", find("⏱ 0:%d+", nil, true)); key("H"); run(0.6); ok("Tastenliste auf Wunsch", find("Steuerung") and find("Zurück zur Zentrale")); key("H")
ok("nirgends Kilo-Rest", not find("t"))
local Tut = loadC(cMain.Tutor, "src/client/Tutor.luau"); ok("Tutorial startet nach der Geschichte", Tut.on and find("Tutorial 1 von 7", nil, true))
shot.ui("anzeige")
-- Graben von Hand
ch:PivotTo(CFrame.new(P(-14, 40))); cam.CFrame = CFrame.lookAt(P(-8, 56, 18), P(-22, 40, 0))
run(0.3); shot.world("markierung"); mouse(true); run(2); local full0 = U.carried; ok("direkt in den Rucksack: " .. tostring(full0), full0 > 0 and #N.workspace.Kapseln:GetChildren() == 0); run(12); mouse(false); quiet("Graben")
ok("gegraben", g.byHand > 5); ok("Kapseln sichtbar", #N.workspace.Kapseln:GetChildren() > 0); ok("Besen in der Hand oder Loeffel", ch:FindFirstChild("Werkzeug")); ok("voll erkannt", U.full)
key("Q"); run(0.5); ok("Q bringt zurueck", (root.Position - V.new(24, 5, 0)).Magnitude < 3)
ch:PivotTo(CFrame.new(14, 4, -13)); ok("Luke zum Verkaufen", use("e_sell")); ok("Geld bekommen", g.money >= 10); run(1); ok("Tutorial: weiter zum Skilltree", find("Tutorial 3 von 7", nil, true))
key("K"); run(0.4); press(X.t("unlock_n", 10)); ok("Beutesack sofort dabei", g.own.sack == 1 and ch:FindFirstChild("Beutesack")); U.close(); run(0.6); key("U"); run(0.3); U.close(); run(0.4); ok("Tutorial: Truhe", find("Tutorial 5 von 7", nil, true))
do local cc = GS.cell(C.CHEST_FIRST.i, C.CHEST_FIRST.k); local x, z = GS.pos(cc); ch:PivotTo(CFrame.new(P(x + 6, z))); cam.CFrame = CFrame.lookAt(P(x + 14, z + 14, 16), P(x, z, 0)); local m0 = g.money; mouse(true); run(8); mouse(false); ok("Truhe ausgegraben", g.looted[cc] and g.money > m0 + 100) end
run(0.6); press(X.t("next")); press(X.t("next")); ok("Tutorial fertig", not Tut.on and g.marks.tutor); quiet("Tutorial")
ch:PivotTo(CFrame.new(P(-70, 0))); ok("mit Herrn Krause reden", use("e_talk")); shot.ui("krause"); for i = 1, 7 do press(X.t("next") .. "  (" .. i .. "/8)") end; ok("Krause erklaert alles", find(X.t("kr_8"))); press(X.t("kr_tut")); ok("Tutorial noch einmal", Tut.on); Tut.stop(false); quiet("Krause")
-- Freischalten ruestet sofort aus, auch auf der Slot-Leiste
g.money = 1e6; for _, id in { "spaten", "spitzhacke", "boeller", "hammer" } do N.net:FireServer("skill", id); run(0.4); ok("Slot nach Freischalten " .. id, U.slot == id and ch.Werkzeug:GetAttribute("Art") == id) end; g.own.spaten, g.own.spitzhacke, g.own.boeller, g.own.hammer, g.tech.spaten, g.tech.spitzhacke, g.tech.boeller, g.tech.hammer = nil; g.booms = 0; N.net:FireServer("slot", "loeffel"); U.slot = "loeffel"; run(0.8)
do local n0, n1 = 0, 0; g:rain(5); for _, e in g.chests do if e.rain then n0 += 1; ok("feste Sorte", e.kind == C.RAIN) end end; local g0 = g; local h = GS.load(g:save()); g = g0; for _, e in h.chests do if e.rain then n1 += 1; ok("gleich offen", h:chestOpen(e)) end end; ok("gekaufte Truhen gespeichert " .. n0 .. " " .. n1, n0 == 5 and n1 == 5) end
-- Laden, Skilltree, Upgrades in beiden Sprachen
g.money = 1e10; g.earned = 5000
key("K"); run(0.6); shot.ui("skilltree")
local function out(k) if not U.isOpen() then N.net:FireServer("aussteigen"); run(0.5); key(k); run(0.6) end end -- ein neues Fahrzeug setzt einen gleich hinein
for _ = 1, 40 do for _, t in C.TECH do if not g.tech[t.id] then out("K"); for _, b in U.gui:GetDescendants() do if b.ClassName == "TextLabel" and b.Text == X.t(t.id) and b.Parent.ClassName == "TextButton" and b.Parent.Parent.ClassName == "ScrollingFrame" then b.Parent.Activated:Fire(); local go = find("Freischalten für", nil, true) or find(X.t("unlock_free")); if go then go.Activated:Fire() end; break end end; run(0.1) end end; run(0.6); local all = true; for _, t in C.TECH do all = all and g.tech[t.id] end; if all then break end end
for _, t in C.TECH do ok("freigeschaltet " .. t.id, g.tech[t.id]) end; N.net:FireServer("aussteigen"); run(0.3); N.net:FireServer("kaufen", "minibagger"); run(0.6); do local sits; for _, q in ch:GetChildren() do sits = sits or q:GetAttribute("Auto") == "minibagger" end; ok("sitzt im neuen Fahrzeug", sits) end; N.net:FireServer("aussteigen"); run(0.5); shot.ui("skilltree_frei")
cam.CFrame = CFrame.lookAt(V.new(24, 16, 14), V.new(24, 6, -50)); shot.world("laeden"); for id, name in { dinge = "dinge", maschinen = "maschinen", figur = "figur" } do ch:PivotTo(CFrame.new(C.SPOT[id][1], 4, C.SPOT[id][2] + 9)); ok("Laden " .. id, use("e_shop")); ok("offen " .. id, U.tab == "up" and find(X.t("w_" .. name))); shot.ui("laden_" .. id); U.close() end; quiet("Laden")
key("L"); run(0.6); ok("L oeffnet Laden", U.isOpen())
for _ = 1, 40 do out("L"); local all = U.gui:GetDescendants(); for i = #all, 1, -1 do local o = all[i]; if o.Parent and o.ClassName == "TextButton" and string.match(o.Text, "^[%d%.,]+ .-%$$") then o.Activated:Fire() end end; run(0.6) end
for _ = 1, 3 do for _, id in { 'magnet', 'detektor', 'autospaten', 'drohne', 'sternenspaten', 'superboeller', 'laser', 'mini_fahr', 'mini_flug', 'minibagger', 'bagger', 'schaufelrad' } do N.net:FireServer('kaufen', id) end end; run(1); N.net:FireServer('aussteigen'); run(0.5)
for _, s in C.SHOP do if not s.again then ok("gekauft " .. s.id, g:has(s.id)) end end
U.close(); key("U"); run(0.6); shot.ui("upgrades")
for _ = 1, 75 do for _, o in U.gui:GetDescendants() do if o.Parent and o.ClassName == "TextButton" and string.match(o.Text, "^[%d%.,]+ .-%$$") then o.Activated:Fire() end end; run(0.3) end
for _, u in C.UPS do ok("Upgrade voll " .. u.id, g.ups[u.id] == u.max) end; quiet("Upgrades")
ok("Slots: " .. table.concat(U.list, " "), #U.list == 8); for _, w in { "w_station", "w_price", "w_set" } do press(X.t(w)); shot.ui(w) end
press(X.t("s_lang")); ok("Englisch", find("Left to steal") and find("Rewards")); press(X.t("s_lang")); ok("Deutsch", find("Noch zu klauen"))
U.close(); quiet("Fenster")
-- Fahrzeuge
for _, id in { "minibagger", "bagger", "schaufelrad", "titan" } do
	local m; for _, q in N.workspace.Fahrzeuge:GetChildren() do if q:GetAttribute("Auto") == id then m = q end end
	ok("steht bereit " .. id, m); ch:PivotTo(CFrame.new(m:GetPivot().Position + V.new(4, 4, 0))); run(0.5)
	ok("einsteigen " .. id, use("e_drive")); run(0.3); ok("faehrt " .. id, m.Parent == ch and ch.Humanoid.HipHeight > 5)
	ch:PivotTo(CFrame.new(P(-30, 40, if id == "titan" then 30 else 10))); cam.CFrame = CFrame.lookAt(P(0, 70, 50), P(-44, 34, 0))
	local h0 = g.byHand; mouse(true); run(3); mouse(false); ok("graebt " .. id .. " " .. math.floor(g.byHand - h0), g.byHand - h0 > 100)
	if id == "bagger" then shot.world("bagger") end
	key("F"); run(0.5); ok("ausgestiegen " .. id, m.Parent == N.workspace.Fahrzeuge and ch.Humanoid.HipHeight == 2); quiet("Auto " .. id)
end
ch:PivotTo(CFrame.new(P(-30, -40))); cam.CFrame = CFrame.lookAt(P(-20, -24, 18), P(-36, -40, 0)); run(0.3); key("G"); run(0.3); ok("Boeller im Slot", U.slot == "boeller"); local b0, c0 = g.booms, g.byHand; mouse(true); run(1); mouse(false); run(3); ok("Boeller geworfen", g.booms < b0); ok("Beute bleibt im Loch", #N.workspace.Kapseln:GetChildren() > 0); key("One"); run(0.2); ok("Slot 1", U.slot == "loeffel"); quiet("Boeller")
-- Bauen: eine ganze Strasse mit der Maus
key("Q"); run(0.3); key("B"); run(1.5); ok("Baumodus", Bau.on and find(X.t("b_done"))); shot.ui("baumodus")
local W = C.DECK.w; local function T(x, z) return z * W + x + 1 end
local function aim(t) local p = B.tilePos(t); local cf = cam.CFrame:PointToObjectSpace(p); local k = math.tan(math.rad(35)); N.mouse = roblox.Vector2.new((cf.X / -cf.Z / (k * VP.X / VP.Y) + 1) * VP.X / 2, (1 - cf.Y / -cf.Z / k) * VP.Y / 2); if finger then finger.Position = roblox.Vector3.new(N.mouse.X, N.mouse.Y - INSET, 0); Input.TouchMoved:Fire(finger, false) end end
local function build(id, t, dir) Bau.pick(id); while Bau.dir ~= (dir or 0) do Bau.dir = dir or 0 end; aim(t); run(0.1); ok("Maus trifft Platz", HANDY or Bau.at == t); mouse(true); run(0.1); mouse(false); run(0.1); ok("gebaut " .. id, g.factory.b[t] and g.factory.b[t].id == id) end
Bau.pick("band"); aim(T(2, 12)); run(0.1); mouse(true); for x = 2, 13 do aim(T(x, 12)); run(0.15) end; for z = 13, 15 do aim(T(13, z)); run(0.15) end; ok("Meterpreis zu sehen", find("30 m", nil, true) or find("m  ·  ", N.workspace, true)); shot.world("band_ziehen", true); mouse(false); run(0.4)
ok("Baender gezogen", g.factory.b[T(5, 12)] and g.factory.b[T(5, 12)].dir == 0 and g.factory.b[T(13, 13)].dir == 1); ok("Kurve", B.b[T(13, 12)].key:find("kurve"))
for i, id in { "einwurf", "", "trenner", "", "brecher", "presse", "", "mischer", "", "ofen", "walzwerk" } do if id ~= "" then local t = T(i, 12); if g.factory.b[t] then Bau.pick("remove"); aim(t); run(0.1); mouse(true); run(0.1); mouse(false); run(0.1); ok("abgerissen", not g.factory.b[t]) end; build(id, t, 0) end end
build("rampe", T(13, 16), 1); Bau.pick("remove"); aim(T(13, 14)); run(0.1); mouse(true); run(0.1); mouse(false); run(0.1); build("schmiede", T(13, 14), 1) 
quiet("Bauen")
for i, id in { "roboter1", "roboter2", "roboter3" } do build(id, T(1, 15 + i * 2), 0); for x = 2, 4 do build("band", T(x, 15 + i * 2), 0) end; build("rampe", T(5, 15 + i * 2), 0) end
for i = 1, 4 do build("windrad", T(20, i * 4), 0) end
build("verteiler", T(16, 8), 0); build("sortierer", T(18, 8), 0); build("zusammen", T(17, 10), 0)
Bau.pick("mk"); aim(T(3, 12)); run(0.1); mouse(true); run(0.1); mouse(false); run(0.2); ok("Mk2", g.factory.b[T(3, 12)].mk == 2)
g.factory.b[T(1, 12)].stock = { erde = 300, stein = 300, tief = 300 }
run(20); quiet("Fabrik"); local was = cam.CFrame; cam.CFrame = CFrame.lookAt(B.tilePos(T(2, 21)) + V.new(-2, 24, 16), B.tilePos(T(8, 13))); shot.world("fabrik"); cam.CFrame = was
key("B"); run(0.3); ok("Baumodus aus", not Bau.on)
local e0 = g.earned; run(60); ok("Fabrik verdient " .. math.floor(g.earned - e0), g.earned - e0 > 500); quiet("Fabrik laeuft")
ok("Kisten sichtbar", #N.workspace.Kisten:GetChildren() > 3); ok("Roboter unterwegs", next(B.robots))
-- Sortierer waehlen
ch:PivotTo(CFrame.new(B.tilePos(T(18, 8)) + V.new(3, 3, 0))); ok("Sortierer E", use("e_sort")); press("Golderz"); ok("Golderz gewaehlt", g.factory.b[T(18, 8)].mat == "golderz")
-- Hoehe des Bodens stimmt mit der Rechnung ueberein
local off = 0; for cc, d in g.depth do local x, z = GS.pos(cc); local h = N.height[math.floor(x / 4) .. "," .. math.floor(z / 4)]; if math.abs(h + d - GS.top(g.side, x, z)) > 0.4 and not g.dirty[cc] then off += 1 end end; ok("Boden stimmt, daneben: " .. off, off == 0)
-- Haus
g.part = 4; run(1); for _, cc in select(2, g:houseCells()) do g:take(cc, 1e6, 4, {}) end; run(1)
local hx, hy = GS.houseSpot(g.side); ch:PivotTo(CFrame.new(hx, hy + 4, 0)); for i = 1, 4 do ok("Haken " .. i, use("e_hook")) end; cam.CFrame = CFrame.lookAt(V.new(hx + 38, hy + 26, 46), V.new(hx, hy + 2, 0)); shot.world("haus"); ch:PivotTo(CFrame.new(hx + 16, hy + 4, 9)); for i = 1, 5 do ok("Kurbel " .. i, use("e_crank")) end; run(9); ok("Haus weg", g.house == "weg"); quiet("Haus")
g.part = 7; run(1); cam.CFrame = CFrame.lookAt(V.new(40, 150, -190), B.SKY); shot.world("station")
-- zweiter Spieler: Erde waechst
local side = g.side; local two = join(2, "Zwei"); run(1); ok("Erde waechst mit dem Team", g.side > side); quiet("Zweiter")
N.active = two; N.net.OnServerEvent:Fire(two, "neu"); run(0.5); ok("Gast darf nicht loeschen", g.earned > 100)
for _, bad_ in { { "graben", V.new(0 / 0, 0, 0) }, { "bauen", "x", 5, {} }, { "bauen", -5, "band", 0 / 0 }, { "bauen", 1.5, "band", 0 }, { "skill", {} }, { "kaufen", 5 }, { "sortieren", 1 }, { "drehen", 1, "x" }, { "einsteigen", 5 }, { "boeller", V.new(1e9, 0, 0) }, { "drehen", T(5, 12), 1 / 0 }, { "bauen", T(25, 2), "band", 1 / 0 }, { "bauen", T(25, 3), "band", 0 / 0 }, { "holen", {} }, { "gibtsnicht" }, { 5 }, { "aufwerten", {} }, { "abreissen", "a" }, { "einwurf", {} }, { "upgrade", {} }, { "graben", "a" } } do N.net.OnServerEvent:Fire(two, table.unpack(bad_)) end
run(0.5); quiet("Unsinn vom Spieler"); N.active = me
-- Erde leer, naechste
for cc in g.depth do g.nodes[cc] = nil; g:take(cc, 1e9, 4, {}) end; g:afterDig(); run(1); ok("Gewonnen-Karte", find(X.t("win"))); shot.ui("gewonnen")
U.open("price", nil, N.net); ok("nur ein Fenster", not find(X.t("price_sub"))); ok("Zeit gestoppt", g.finish and g.finish > 0)
ch:PivotTo(CFrame.new(-20, -44, 0)); local deep = N.workspace.Fahrzeuge:GetChildren()[1]; deep:PivotTo(CFrame.new(-30, -44, 0))
press(X.t("next_earth")); run(1); ok("Spieler steht oben", ch:GetPivot().Position.Y > 0 and ch:GetPivot().Position.X > 0); ok("Fahrzeug steht oben", deep:GetPivot().Position.X > 0 and deep:GetPivot().Position.Y > -1)
deep:PivotTo(CFrame.new(-30, 0, 0)); ch:PivotTo(CFrame.new(C.SPOT.holen[1], 4, C.SPOT.holen[2])); ok("herholen", use("e_cars")); run(0.3); ok("Fahrzeug geholt", deep:GetPivot().Position.X > 0)
-- Tod im Fahrzeug: es bleibt ganz
ch:PivotTo(CFrame.new(deep:GetPivot().Position + V.new(0, 4, 0))); run(0.3); N.net.OnServerEvent:Fire(me, "einsteigen", deep); run(0.3); ok("sitzt drin", deep.Parent == ch); ch.Humanoid.Died:Fire(); run(0.2); ok("Bagger ueberlebt", deep.Parent == N.workspace.Fahrzeuge)
 ok("Erde 2", g.earth == 2 and g:share() > 0.97); ok("Karte weg", not find(X.t("win"))); quiet("Naechste Erde")
-- Speichern, gehen, wiederkommen
run(125); ok("gespeichert", (N.saves or 0) > 0); local money, fac = g.money, #g.factory:save()
two.Parent = nil; N.players.PlayerRemoving:Fire(two); me.Parent = nil; N.players.PlayerRemoving:Fire(me); run(1); quiet("Gehen")
N.clients = {}; me = join(1, "Eins"); N.active = me; N.D[N.players].props.LocalPlayer = me; ready(); run(1); quiet("Wiederkommen")
go = start(me); go(find("Weiterspielen", nil, true).Text); quiet("Weiterspielen")
ok("Stand geladen", g.earth == 2 and #g.factory:save() == fac and g.money >= money * 0.99); ok("Autos wieder da", #N.workspace.Fahrzeuge:GetChildren() >= 3)
-- wer beim Laden geht, wird kein Gastgeber
N.net.OnServerEvent:Fire(me, "neu"); run(1); ok("ganz von vorn", g.earth == 1 and g.earned == 0); ok("alter Himmel weg", #N.workspace.Fahrzeuge:GetChildren() == 0); quiet("Von vorn")
B.reset(); ok("keine Reste", next(B.items) == nil and next(B.robots) == nil)
g.earned = 77; N.net.OnServerEvent:Fire(me, "welt"); run(1); ok("nur eine Welt", g.earned == 77); N.disk.p1.mit = table.clone(N.disk.p1.game); N.disk.p1.mit.owner = 99; N.disk.p1.mit.earned = 5; N.net.OnServerEvent:Fire(me, "welt"); run(1); ok("Freundeswelt geladen", g.earned == 5 and g.owner == 99); N.net.OnServerEvent:Fire(me, "welt"); run(1); ok("zurueck in der eigenen", g.earned == 77 and g.owner == 1); quiet("Welt wechseln")
g.earth = 2; g.earned = 5000; me.Parent = nil; N.players.PlayerRemoving:Fire(me); run(0.5); local keep = N.disk.p1
N.storeFail = true; me = join(1, "Eins"); N.active = me; N.D[N.players].props.LocalPlayer = me; ready(); run(8); start(me)(X.t("l_go")); run(1); me.Parent = nil; N.players.PlayerRemoving:Fire(me); N.storeFail = false; run(1); ok("Ausfall loescht nichts", N.disk.p1 == keep and N.disk.p1.game.earth == 2)
table.clear(N.warnings); quiet("Ausfall")
for k in N.unknown do print("unbekannt: " .. k) end
print(good .. " in Ordnung, " .. bad .. " Fehler"); shot.done()
if bad > 0 then error("Fehler") end
