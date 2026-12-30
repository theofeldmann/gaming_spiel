--!nonstrict
-- Speichern im Roblox-Datenspeicher. Klappt das nicht, laeuft das Spiel ohne Speichern weiter.
local Store = game:GetService("DataStoreService")
local Run = game:GetService("RunService")
local C = require(game:GetService("ReplicatedStorage").Shared.Config)
local S = {}
local ok, store = pcall(function()
	return Store:GetDataStore(C.STORE)
end)

-- Gibt den Spielstand zurueck und, wenn etwas nicht geht, warum
function S.load(p)
	if not ok then
		return nil, if Run:IsStudio() then "studio" else "aus"
	end
	for try = 1, 3 do
		local good, v = pcall(function()
			return store:GetAsync("p" .. p.UserId)
		end)
		if good then
			return v, nil
		end
		if Run:IsStudio() then
			return nil, "studio"
		end
		task.wait(try)
	end
	return nil, "aus"
end

-- Gastgeber: sein Spielstand. Mitspieler bekommen den gemeinsamen Stand nur, wenn er weiter ist als ihr eigener.
function S.save(p, data, isHost, force, d)
	if not ok then
		return false
	end
	local good = pcall(function()
		store:UpdateAsync("p" .. p.UserId, function(old)
			old = old or {}
			local before = old.game
			if force or not before or before.run == data.run or (isHost and before.earned <= data.earned) or before.earned < data.earned then
				old.game = data
			end
			if d then
				old.carry, old.seen = d.carry, d.seen or old.seen
			end
			return old
		end)
	end)
	return good
end
return S
