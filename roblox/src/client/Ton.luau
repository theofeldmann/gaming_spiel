--!nonstrict
-- Geraeusche, die in Roblox schon eingebaut sind
local T = { on = true }
local Sound = game:GetService("SoundService")
local S = {
	klick = { "clickfast.wav", 0.4, 1 }, stich = { "splat.wav", 0.16, 1.5 }, stein = { "collide.wav", 0.3, 1.3 }, geld = { "electronicpingshort.wav", 0.35, 1.2 }, bauen = { "snap.mp3", 0.5, 1 }, weg = { "snap.mp3", 0.4, 0.7 },
	frei = { "victory.wav", 0.35, 1.2 }, nein = { "button.wav", 0.35, 0.7 }, knall = { "collide.wav", 0.9, 0.5 }, rakete = { "Rocket whoosh 01.wav", 0.25, 1 }, wurf = { "swordslash.wav", 0.4, 0.8 },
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
return T
