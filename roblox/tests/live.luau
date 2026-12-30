-- Prueft den echten Ablauf ohne Studio: Lobby, eigener Server fuers Team, Kauf-Belege: lune run tests/live [server]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local N = require("./nachbau")
local V, CFrame = roblox.Vector3, roblox.CFrame
local good, bad = 0, 0
local function ok(what, v) if v then good += 1 else bad += 1; print("FEHLER: " .. what) end end
local function quiet(where) for _, e in N.errors do bad += 1; print("ABSTURZ (" .. where .. "): " .. e:sub(1, 400)) end; for _, w in N.warnings do if not w:find("Modell") then bad += 1; print("WARNUNG (" .. where .. "): " .. w:sub(1, 300)) end end; table.clear(N.errors); table.clear(N.warnings) end
local game_ = process.args[1] == "server"
if game_ then N.disk.p2 = { game = { run = 7, owner = 2, earned = 9e9 }, last = "game" }; N.disk.p1 = { post = { k_geld1 = 1 } }; N.D[N.game].props.PrivateServerId = "srv-1"; N.maps.Runden = { ["srv-1"] = { leader = 2, diff = "schwer", size = 3, new = true } } end
local load_ = N.runtime("server")
local main, path = N.script("src/server", "init.server.luau")
local C = load_(nil, "src/shared/Config.luau")
C.robux.k_geld2.nr = 555
local GS, g = load_(nil, "src/shared/Game.luau"), nil
local old = GS.new; GS.new = function(...) g = old(...); return g end
load_(main, path); N.net = N.rs.Netz
local got = {}
local function join(id, name, at)
	local p = N.new("Player"); p.Name = name; N.D[p].props.UserId = id
	local ch = N.new("Model"); ch.Name = name
	local root = N.new("Part"); root.Name = "HumanoidRootPart"; root.Size = V.new(2, 2, 1); root.CFrame = CFrame.new(at); root.Parent = ch
	N.new("Humanoid").Parent = ch; ch.PrimaryPart = root; ch.Parent = N.workspace; N.D[p].props.Character = ch; p.Parent = N.players
	local s = { Fire = function(_, what, ...) got[p] = got[p] or {}; got[p][what] = { ... } end }
	N.clients[p] = { ready = true, signal = s }; N.players.PlayerAdded:Fire(p); return p
end
local MID = V.new(table.unpack(C.SPOT.lobby))
local a, b = join(1, "Eins", V.new(0, 5, 0)), join(2, "Zwei", V.new(0, 5, 0)); N.step(1 / 30, 60); quiet("Start")
if not game_ then
	ok("beide in der Lobby", got[a].lobby and got[b].lobby and g == nil)
	b.Character:PivotTo(CFrame.new(MID + V.new(-13.5, 4, -3.5))); N.step(1 / 30, 20); a.Character:PivotTo(CFrame.new(MID + V.new(-13.5, 4, -3.5))); N.step(1 / 30, 20)
	ok("beide auf dem Platz, Zwei fuehrt", got[a].platz[1].leader == 2 and #got[a].platz[1].names == 2)
	N.net.OnServerEvent:Fire(a, "platz_wahl", "leicht", 1); N.step(1 / 30, 10); ok("nur wer fuehrt, waehlt", got[a].platz[1].diff == "mittel")
	N.net.OnServerEvent:Fire(b, "platz_wahl", "leicht", 1); N.step(1 / 30, 10); ok("Platz nie kleiner als das Team", got[a].platz[1].diff == "leicht" and got[a].platz[1].size == 2)
	local c = join(3, "Drei", V.new(0, 5, 0)); N.step(1 / 30, 30); c.Character:PivotTo(b.Character:GetPivot()); N.step(1 / 30, 20); ok("Dritter passt nicht drauf", #got[a].platz[1].names == 2 and got[c].sag[1] == "platz_voll")
	N.net.OnServerEvent:Fire(b, "platz_start", true); N.step(1 / 30, 30); b.Character:PivotTo(CFrame.new(MID + V.new(0, 4, 40))); N.step(1 / 30, 240)
	ok("Wer auswaehlt, geht: nichts startet", #N.teleports == 0 and got[a].platz[1].leader == 1); a.Character:PivotTo(CFrame.new(MID + V.new(0, 4, 40))); c.Character:PivotTo(CFrame.new(MID + V.new(0, 4, 40))); N.step(1 / 30, 20)
	b.Character:PivotTo(CFrame.new(MID + V.new(-13.5, 4, -3.5))); N.step(1 / 30, 20); a.Character:PivotTo(CFrame.new(MID + V.new(-13.5, 4, -3.5))); N.step(1 / 30, 20); N.net.OnServerEvent:Fire(b, "platz_wahl", "leicht", 2); N.step(1 / 30, 10)
	N.net.OnServerEvent:Fire(b, "platz_start", true); N.step(1 / 30, 240); quiet("Start vom Platz")
	local t = N.teleports[1]; ok("Reise in den eigenen Server", #N.teleports == 1 and t.code == "code" and #t.list == 2 and t.data.diff == "leicht" and N.maps.Runden["srv-1"].leader == 2)
	-- Kauf-Belege: genau einmal, auch wenn Roblox doppelt fragt
	local receipt = N.D[N.services.MarketplaceService].props.ProcessReceipt
	for _ = 1, 2 do ok("Beleg angenommen", receipt({ PlayerId = 1, ProductId = 555, PurchaseId = "x1" }).Name == "PurchaseGranted") end
	ok("nur einmal gutgeschrieben", N.disk.p1.post.k_geld2 == 1); ok("Unbekanntes bleibt offen", receipt({ PlayerId = 1, ProductId = 9, PurchaseId = "x2" }).Name == "NotProcessedYet")
	N.storeFail = true; ok("Ausfall: Roblox fragt spaeter noch einmal", (function() local r; N.task.spawn(function() r = receipt({ PlayerId = 1, ProductId = 555, PurchaseId = "x3" }) end); N.step(1 / 30, 300); return r end)().Name == "NotProcessedYet"); N.storeFail = false
	N.net.OnServerEvent:Fire(a, "testkauf", "k_geld3"); N.step(1 / 30, 10); ok("Testkauf geht nur in Studio", not N.disk.p1.post.k_geld3)
else
	ok("Spiel laeuft sofort", g and g.diff == "schwer" and got[a].hallo and got[b].hallo and not got[a].lobby); ok("Erde fuer drei", g.side >= C.SIDE[3]); ok("Welt gehoert Zwei", g.owner == 2 and got[b].hallo[1].host)
	ok("alte Welt ohne Freigabe bleibt", N.disk.p2.game.run == 7); ok("Postfach beim Betreten eingeloest", not N.disk.p1.post)
	N.storeFail = true; local d = join(4, "Vier", V.new(0, 5, 0)); N.step(1 / 30, 400); N.storeFail = false; N.disk.p4 = { post = { k_geld1 = 1 } }; N.D[N.services.MarketplaceService].props.ProcessReceipt({ PlayerId = 4, ProductId = 555, PurchaseId = "z" }); N.step(1 / 30, 30); ok("ohne Speichern bleibt der Kauf im Postfach", N.disk.p4.post.k_geld1 == 1 and N.disk.p4.post.k_geld2 == 1); table.clear(N.warnings); d.Parent = nil; N.players.PlayerRemoving:Fire(d)
	ok("keine Lobby gebaut", not N.workspace.Welt:FindFirstChild("Meer"))
	local receipt = N.D[N.services.MarketplaceService].props.ProcessReceipt; local m = g.money; receipt({ PlayerId = 1, ProductId = 555, PurchaseId = "y1" }); N.step(1 / 30, 30); ok("Kauf kommt im Spiel an", g.money >= m + 14 * 250 and g.paid)
	-- Fahrzeug nach der Fahrt: Roblox bewegt beim Fahren nur die Teile, nicht den Bezugspunkt des Modells
	g.money = 1e6; g.tech.minibagger = true; N.net.OnServerEvent:Fire(a, "kaufen", "minibagger"); N.step(1 / 30, 10); N.net.OnServerEvent:Fire(a, "aussteigen"); N.step(1 / 30, 10)
	local car = N.workspace.Fahrzeuge:GetChildren()[1]; a.Character:PivotTo(CFrame.new(car:GetPivot().Position + V.new(0, 3, 4))); N.step(1 / 30, 5); N.net.OnServerEvent:Fire(a, "einsteigen", car); N.step(1 / 30, 10)
	ok("im Fahrzeug", car.Parent == a.Character)
	local away = CFrame.new(-50, 0, 30); for _, x in a.Character:GetDescendants() do if N.D[x].class:find("Part") then N.D[x].props.CFrame = away * N.D[x].props.CFrame end end
	N.net.OnServerEvent:Fire(a, "aussteigen"); N.step(1 / 30, 10); local seat = a.Character.HumanoidRootPart.CFrame.Position
	local far = 0; for _, x in car:GetDescendants() do if N.D[x].class:find("Part") then far = math.max(far, (N.D[x].props.CFrame.Position - seat).Magnitude) end end
	ok("Fahrzeug bleibt beim Aussteigen da, abgestellt " .. math.round(far) .. " Studs entfernt", car.Parent == N.workspace.Fahrzeuge and far < 14)
	-- fehlt der Koerper gerade, kommt das Fahrzeug trotzdem zurueck auf den Parkplatz
	a.Character:PivotTo(CFrame.new(car:GetPivot().Position + V.new(0, 3, 4))); N.step(1 / 30, 5); N.net.OnServerEvent:Fire(a, "einsteigen", car); N.step(1 / 30, 10); ok("wieder im Fahrzeug", car.Parent == a.Character)
	local body = a.Character.HumanoidRootPart; body.Parent = nil; N.net.OnServerEvent:Fire(a, "aussteigen"); N.step(1 / 30, 10); ok("ohne Koerper: Fahrzeug nicht verloren", car.Parent == N.workspace.Fahrzeuge and car:GetAttribute("Frei") == true); body.Parent = a.Character
	g.paid = false; g.time = 3000.4; for cc in g.depth do g.nodes[cc] = nil; g:take(cc, 1e9, 4, {}) end; g:afterDig(); N.step(1 / 30, 60); ok("Zeit gespeichert", N.ordered.Zeit_schwer_frei["1"] == 3000 and N.ordered.Zeit_schwer_frei["2"] == 3000)
	b.Parent = nil; N.players.PlayerRemoving:Fire(b); N.step(1 / 30, 10); ok("alte Welt bleibt auch beim Gehen", N.disk.p2.game.run == 7 and N.disk.p2.mit.run ~= 7); N.net.OnServerEvent:Fire(a, "lobby"); N.step(1 / 30, 10); ok("zurueck in die Lobby", N.teleports[1].id == 77 and N.teleports[1].list[1] == a and not N.teleports[1].code)
	N.net.OnServerEvent:Fire(a, "testgeld"); ok("kein Testgeld im echten Spiel", not g.test)
end
quiet("Ende"); print(good .. " in Ordnung, " .. bad .. " Fehler"); if bad > 0 then error("Fehler") end
