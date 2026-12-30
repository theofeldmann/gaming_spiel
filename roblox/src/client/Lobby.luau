--!nonstrict
-- Treffpunkt: Startfenster auf dem Startplatz, Ranglisten, Schilder
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local X = require(RS.Shared.Texts)
local U = require(script.Parent.Ui)
local L = { on = false, pads = {} }
local COL = U.COL
local BOLD = Enum.Font.BuilderSansExtraBold
local MID = Enum.TextXAlignment.Center
local net, card, info, ranks, world, sure
local plus, tFlip = false, 0

local function find(name)
	local w = workspace:FindFirstChild("Welt")
	local p = w and w:FindFirstChild(name)
	return p and p:FindFirstChild("Tafel")
end

-- ---------- Tafeln ----------
local function board(d)
	local g = find("Rang_" .. d.id)
	if not g or not ranks then
		return
	end
	g:ClearAllChildren()
	U.label(g, X.t(d.id), 76, 0, 18, 800, 90, COL.money, BOLD, MID)
	U.label(g, X.t("rang_head"), 44, 0, 104, 800, 50, COL.text, BOLD, MID)
	U.label(g, X.t(if plus then "rang_plus" else "rang_frei"), 38, 0, 154, 800, 46, if plus then COL.violet else COL.green, BOLD, MID)
	local list = ranks[d.id][if plus then "plus" else "frei"]
	for i, e in list do
		local y = 216 + (i - 1) * 60
		local f = U.round(U.frame(g, 30, y, 740, 54, if i <= 3 then COL.card2 else COL.card), 12)
		U.label(f, tostring(i), 38, 14, 0, 60, 54, if i == 1 then COL.money else COL.soft, BOLD)
		local n = U.label(f, e[1], 36, 80, 0, 430, 54, COL.text, BOLD)
		n.TextScaled = true
		U.make("UITextSizeConstraint", n, { MaxTextSize = 36, MinTextSize = 18 })
		U.label(f, X.time(e[2]), 38, 510, 0, 214, 54, COL.money, BOLD, Enum.TextXAlignment.Right)
	end
	if #list == 0 then
		U.label(g, X.t("rang_leer"), 42, 60, 400, 680, 120, COL.soft, BOLD, MID)
	end
end
local function boards()
	for _, d in C.DIFF do
		board(d)
	end
end
function L.ranks(r)
	ranks = r
	boards()
end
local function sign(i)
	local g = find("Platz" .. i)
	local e = L.pads[i]
	if g and e then
		local n = #e.names
		g.Text.Text = if e.wait then X.t("platz_los", e.wait) elseif n == 0 then X.t("platz_frei", i) else X.t("platz_n", e.diff, n, e.size)
		g.Text.TextColor3 = if e.wait then COL.money elseif n == 0 then COL.green else COL.text
	end
end
function L.sign(i, e)
	L.pads[i] = e
	sign(i)
end

-- ---------- Startfenster ----------
local function close()
	if card then
		card:Destroy()
		card = nil
	end
end
local function draw()
	close()
	if not info then
		return
	end
	local mine = info.leader == Players.LocalPlayer.UserId
	local w, h = math.min(980, U.w - 24), if mine and not info.wait then 520 else 210
	card = U.round(U.make("Frame", U.gui, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(w, h), BackgroundColor3 = COL.bg, BackgroundTransparency = 0.06, ZIndex = 8, Active = true }), 18)
	U.edge(card, COL.violet, 2)
	local team = X.t("l_team", table.concat(info.names, ", ")) .. " (" .. #info.names .. "/" .. info.size .. ")"
	if info.wait or not mine then
		U.label(card, if info.wait then X.t("platz_los", info.wait) else X.t(info.diff) .. " · " .. #info.names .. " / " .. info.size, 40, 0, 14, w, 60, COL.money, BOLD, MID)
		U.label(card, if info.wait then team else X.t("l_wait", info.names[1] or ""), 24, 20, 76, w - 40, 60, COL.text, nil, MID)
		U.label(card, X.t("l_leave"), 20, 20, 146, w - 40, 40, COL.soft, nil, MID)
		return
	end
	U.label(card, X.t("l_diff"), 26, 24, 12, w - 48, 36, COL.text, BOLD)
	local cw = (w - 48 - 36) / 4
	for i, d in C.DIFF do
		local on = info.diff == d.id
		local b = U.button(card, "", 24 + (i - 1) * (cw + 12), 54, cw, 150, if on then COL.deep else COL.card, function()
			sure = false
			net:FireServer("platz_wahl", d.id, info.size)
		end)
		U.edge(b, if on then COL.violet else COL.line, if on then 3 else 1.5)
		U.label(b, X.t(d.id), 26, 14, 8, cw - 28, 36, if on then COL.money else COL.text, BOLD)
		local t = U.label(b, X.t(d.id .. "_d"), 19, 14, 44, cw - 28, 98, COL.soft)
		t.TextYAlignment = Enum.TextYAlignment.Top
	end
	U.label(card, X.t("l_size"), 26, 24, 214, w - 48, 36, COL.text, BOLD)
	for n = 1, #C.SIDE do
		local on = info.size == n
		local b = U.button(card, tostring(n), 24 + (n - 1) * 96, 254, 84, 60, if on then COL.deep else COL.card, function()
			net:FireServer("platz_wahl", info.diff, n)
		end)
		b.TextSize = 30
		U.edge(b, if on then COL.violet else COL.line, if on then 3 else 1.5)
	end
	U.label(card, team, 22, 424, 254, w - 448, 60, COL.soft)
	local both = world ~= nil
	local half = if both then (w - 60) / 2 else w - 48
	if both then
		local b = U.button(card, X.t("l_more", X.percent(world.share), world.diff), 24, 334, half, 74, COL.violet, function()
			net:FireServer("platz_start", false)
		end)
		b.TextWrapped = true
	end
	local b = U.button(card, X.t(if sure then "l_sure" else "l_go"), if both then 36 + half else 24, 334, half, 74, if sure then Color3.fromHex("8c2f4a") elseif both then COL.card2 else COL.violet, function()
		if both and not sure then
			sure = true
			draw()
		else
			sure = false
			net:FireServer("platz_start", true)
		end
	end)
	b.TextWrapped = true
	U.label(card, X.t("l_leave"), 20, 24, 424, w - 48, 40, COL.soft, nil, MID)
	card.Size = UDim2.fromOffset(w, 476)
end
function L.pad(e)
	if not e or not info or e.pad ~= info.pad then
		sure = false
	end
	info = e
	if e then
		U.close()
	end
	draw()
end
function L.start(n, w)
	net, world = n, w
	L.on, info, sure = true, nil, false
	draw()
end
function L.stop()
	L.on, info = false, nil
	close()
end
function L.redraw()
	draw()
	boards()
	for i in L.pads do
		sign(i)
	end
end
function L.step(dt)
	if not L.on then
		return
	end
	tFlip += dt
	if tFlip > 9 then
		tFlip = 0
		plus = not plus
		boards()
	end
	local w = workspace:FindFirstChild("Welt")
	local mid = CFrame.new(C.SPOT.lobby[1], C.SPOT.lobby[2] + 24, C.SPOT.lobby[3])
	for _, m in w and w:GetChildren() or {} do
		if m.Name == "Ring" then
			m:PivotTo(mid * CFrame.Angles(0, os.clock() * 0.12, 0))
		end
	end
end
return L
