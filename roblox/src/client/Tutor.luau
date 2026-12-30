--!nonstrict
-- Tutorial nach der Geschichte und das Gespraech mit Herrn Krause am Fenster.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local G = require(RS.Shared.Game)
local X = require(RS.Shared.Texts)
local Ton = require(script.Parent.Ton)
local B = require(script.Parent.Bild)
local U = require(script.Parent.Ui)
local T = { on = false }
local me = Players.LocalPlayer
local green = Color3.fromHex("7df0ae")
local net, get, step, card, marker, beam, talk = nil, nil, 0, nil, nil, nil, nil
local seen = {}

function T.setup(n, state)
	net, get = n, state
end
local function chestAt()
	local x, z = G.pos(G.cell(C.CHEST_FIRST.i, C.CHEST_FIRST.k))
	return Vector3.new(x, B.floor(x, z), z)
end
local STEPS = {
	{ text = function()
		return X.t(if U.touch then "tut_1" else "tut_1m")
	end, done = function()
		return U.full or seen.sold
	end, at = function()
		return if (U.carried or 0) < 1 then Vector3.new(-14, B.floor(-14, 6), 6) else nil
	end },
	{ text = "tut_2", done = function()
		return seen.sold
	end, at = function(pos)
		return Vector3.new(C.SPOT.verkauf[1], 4, C.SPOT.verkauf[2]), if pos and pos.X < -24 then "home" else nil
	end },
	{ text = function(st)
		return X.t(if st.money >= C.tech.sack.cost then "tut_3" else "tut_3b")
	end, done = function(st)
		return st.tech.sack
	end, at = function(_, st)
		if st.money >= C.tech.sack.cost then
			return nil, "tree"
		end
		return nil, nil
	end },
	{ text = "tut_4", done = function()
		seen.up = seen.up or U.tab == "up" and U.isOpen()
		return seen.up and not U.isOpen()
	end, at = function()
		return nil, "up"
	end },
	{ text = "tut_5", done = function(st)
		return st.marks.z_truhe
	end, at = chestAt },
	{ text = "tut_6", next = true },
	{ text = "tut_7", next = true },
}
local function wipe()
	if card then
		card:Destroy()
		card = nil
	end
	if marker then
		marker.p:Destroy()
		marker = nil
	end
	if beam then
		beam:Destroy()
		beam = nil
	end
	U.point(nil)
end
local text
local function draw()
	wipe()
	local s = STEPS[step]
	local h = if s.next then 178 else 150
	card = U.round(U.frame(U.hud, 12, 124, 292, h, U.COL.bg, 0.06), 14)
	card.Active = true
	U.edge(card, green, 3)
	U.label(card, "⭐ " .. X.t("tut_n", step, #STEPS), 18, 12, 4, 230, 26, green, Enum.Font.BuilderSansExtraBold)
	text = U.label(card, "", 20, 12, 30, 268, if s.next then 88 else 112, U.COL.text, Enum.Font.BuilderSansBold)
	text.TextScaled = true
	U.make("UITextSizeConstraint", text, { MaxTextSize = 21, MinTextSize = 14 })
	local x = U.button(card, "X", 246, 4, 40, 32, U.COL.card2, function()
		T.stop(false)
	end)
	x.TextSize = 18
	if s.next then
		U.button(card, X.t("next"), 12, 122, 268, 48, Color3.fromHex("1f8a4c"), function()
			T.next()
		end)
	end
	U.goalShown(false)
end
function T.goal() -- die erste Truhe, solange das Tutorial zu ihr fuehrt
	return if T.on and step == 5 then chestAt() else nil
end
function T.start()
	T.closeTalk()
	seen, step, T.on = {}, 1, true
	draw()
end
function T.stop(done)
	if not T.on then
		return
	end
	T.on = false
	wipe()
	U.goalShown(true)
	if done then
		Ton.play("frei")
		U.toast(X.t("tut_ende"), green)
	end
	net:FireServer("tutor") -- auch uebersprungen gilt als erledigt
end
function T.next()
	step += 1
	if step > #STEPS then
		return T.stop(true)
	end
	Ton.play("fund")
	draw()
end
function T.sold()
	seen.sold = true
end
function T.redraw() -- nach einem Neuaufbau der Anzeige
	if T.on then
		draw()
	end
end
local clock = 0
function T.step(dt)
	if not T.on or not card then
		return
	end
	clock += dt
	local st = get()
	if not st then
		return
	end
	local s = STEPS[step]
	if s.done and s.done(st) then
		return T.next()
	end
	local t = if type(s.text) == "function" then s.text(st) else X.t(s.text)
	if text.Text ~= t then
		text.Text = t
	end
	local r = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	local at, light = nil, nil
	if s.at then
		at, light = s.at(r and r.Position, st)
	end
	if step == 3 and light and U.pick == nil then
		U.pick = "sack" -- im Skilltree ist das richtige Feld schon ausgewaehlt
	end
	U.point(light)
	if at and r then
		if not marker then
			local p = B.part(Vector3.one, CFrame.new(at), green)
			p.Transparency = 1
			local g = Instance.new("BillboardGui")
			g.Size, g.AlwaysOnTop, g.LightInfluence = UDim2.fromOffset(90, 90), true, 0
			local l = Instance.new("TextLabel")
			l.Size, l.BackgroundTransparency, l.Text, l.TextSize, l.TextColor3, l.Font = UDim2.fromScale(1, 1), 1, "▼", 70, green, Enum.Font.BuilderSansExtraBold
			local e = Instance.new("UIStroke")
			e.Thickness, e.Color = 4, Color3.fromHex("0d2a1c")
			e.Parent = l
			l.Parent = g
			g.Parent = p
			marker = { p = p }
			local a = Instance.new("Attachment")
			a.Parent = p
			marker.a = a
		end
		marker.p.CFrame = CFrame.new(at + Vector3.new(0, 6 + math.abs(math.sin(clock * 4)) * 2, 0))
		if not beam or beam.Parent ~= r then
			if beam then
				beam:Destroy()
			end
			beam = Instance.new("Attachment")
			beam.Position = Vector3.new(0, -1.5, 0)
			local line = Instance.new("Beam")
			line.Attachment0, line.Attachment1 = beam, marker.a
			line.Width0, line.Width1, line.FaceCamera, line.LightEmission, line.Color = 0.5, 1.1, true, 1, ColorSequence.new(green)
			line.Transparency = NumberSequence.new(0.35)
			line.Parent = beam
			beam.Parent = r
		end
	elseif marker then
		marker.p:Destroy()
		marker = nil
		if beam then
			beam:Destroy()
			beam = nil
		end
	end
end

-- ---------- Herr Krause ----------
function T.closeTalk()
	if talk then
		talk:Destroy()
		talk = nil
		U.talking, U.closedAt = false, os.clock() -- derselbe Fingertipp soll nicht auch noch graben
		if U.pad then
			U.pad.Visible = true
		end
	end
end
function T.talk(n)
	n = n or 1
	T.closeTalk()
	local w = math.min(860, U.w - 24)
	talk = U.round(U.make("Frame", U.gui, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(w, 204), BackgroundColor3 = U.COL.bg, BackgroundTransparency = 0.03, ZIndex = 15, Active = true }), 20)
	U.talking = true
	if U.pad then -- der Grabeknopf laege sonst unter dem Gespraech
		U.pad.Visible = false
	end
	U.edge(talk, U.COL.money, 3)
	U.picture(talk, "krause", 10, 22, 150)
	U.label(talk, X.t("krause"), 24, 172, 8, w - 260, 32, U.COL.money, Enum.Font.BuilderSansExtraBold)
	local l = U.label(talk, X.t("kr_" .. n), 22, 172, 42, w - 192, 92, U.COL.text)
	l.TextScaled = true
	U.make("UITextSizeConstraint", l, { MaxTextSize = 23, MinTextSize = 15 })
	U.button(talk, "X", w - 66, 8, 56, 40, U.COL.card2, T.closeTalk)
	Ton.play("klick")
	if n < 8 then
		U.button(talk, X.t("next") .. "  (" .. n .. "/8)", w - 252, 142, 240, 52, Color3.fromHex("1f8a4c"), function()
			T.talk(n + 1)
		end)
	end
	U.button(talk, X.t("kr_tut"), 172, 142, math.min(330, w - 440), 52, U.COL.deep, T.start).TextScaled = true
end
return T
