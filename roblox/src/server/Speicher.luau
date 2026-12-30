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

-- Jeder Spieler behaelt bis zu drei Welten: seine eigene und die, in denen er bei Freunden mitgespielt hat.
-- "game" ist immer die weiteste, sie wird geladen. Ein aelterer Stand ersetzt nie einen neueren.
function S.merge(old, data, force)
	if force then -- "Ganz von vorn"
		old.game, old.other = data, nil
		return old
	end
	local all, found = { old.game }, false
	for _, w in old.other or {} do
		table.insert(all, w)
	end
	for i, w in all do
		if w.run == data.run then
			found = true
			if w.earned <= data.earned then
				all[i] = data
			end
		end
	end
	if not found then
		table.insert(all, data)
	end
	table.sort(all, function(a, b)
		return a.earned > b.earned
	end)
	old.game = table.remove(all, 1)
	old.other = { all[1], all[2] }
	return old
end
function S.save(p, data, force, d)
	if not ok then
		return false
	end
	local good = pcall(function()
		store:UpdateAsync("p" .. p.UserId, function(old)
			old = S.merge(old or {}, data, force)
			if d then
				old.carry, old.seen = d.carry, d.seen or old.seen
			end
			return old
		end)
	end)
	return good
end
return S
