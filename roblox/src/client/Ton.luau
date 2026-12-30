--!nonstrict
-- Geraeusche, die in Roblox schon eingebaut sind
local T = { on = true, music = true }
local Sound = game:GetService("SoundService")
local S = {
	klick = { "clickfast.wav", 0.4, 1 }, stich = { "splat.wav", 0.16, 1.5 }, stein = { "collide.wav", 0.3, 1.3 }, geld = { "electronicpingshort.wav", 0.35, 1.2 }, bauen = { "snap.mp3", 0.5, 1 }, weg = { "snap.mp3", 0.4, 0.7 },
	frei = { "victory.wav", 0.35, 1.2 }, nein = { "button.wav", 0.35, 0.7 }, knall = { "collide.wav", 0.9, 0.5 }, rakete = { "Rocket whoosh 01.wav", 0.25, 1 }, fegen = { "clickfast.wav", 0.3, 1.8 }, wurf = { "swordslash.wav", 0.4, 0.8 },
}
local pool = {}
function T.play(name)
	local e = S[name]
	if not T.on or not e then
		return
	end
	local s = pool[name]
	if not s then
		s = Instance.new("Sound")
		s.SoundId = "rbxasset://sounds/" .. e[1]
		s.Volume = e[2]
		s.Parent = Sound
		pool[name] = s
	end
	s.PlaybackSpeed = e[3] * (0.94 + math.random() * 0.12)
	s:Play()
end

-- Leise Nachtmusik: einzelne Toene aus einer Tonleiter, bei der alles zusammenpasst
local NOTES = { 0, 3, 5, 7, 10, 12, 15 }
local CHORDS = { { 0, 7, 15 }, { -4, 3, 12 }, { -2, 5, 10 }, { -5, 3, 7 } }
local function note(half, vol)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	s.Volume = vol
	s.PlaybackSpeed = 0.42 * 2 ^ (half / 12)
	s.Parent = Sound
	s:Play()
	task.delay(5, function()
		s:Destroy()
	end)
end
local at, beat = 0, 0
function T.step(dt)
	at += dt
	if at < 0.55 then
		return
	end
	at = 0
	if not T.music then
		return
	end
	beat += 1
	local chord = CHORDS[(beat // 16) % #CHORDS + 1]
	if beat % 4 == 1 then
		note(chord[(beat // 4) % 3 + 1] - 12, 0.1)
	elseif math.random() < 0.3 then
		note(NOTES[math.random(#NOTES)], 0.05)
	end
end
return T
