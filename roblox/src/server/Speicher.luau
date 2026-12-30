--!nonstrict
-- Speichern im Roblox-Datenspeicher. Klappt das nicht, laeuft das Spiel ohne Speichern weiter.
local Store = game:GetService("DataStoreService")
local Run = game:GetService("RunService")
local C = require(game:GetService("ReplicatedStorage").Shared.Config)
local S = {}
local ok, store = pcall(function()
	return Store:GetDataStore(C.STORE .. (if Run:IsStudio() then "_Studio" else "")) -- Tests mit Testgeld bleiben getrennt
end)

-- Etwas im Eintrag des Spielers aendern. In Studio ohne Speicherzugriff merkt es sich der Server.
S.memory = {}
function S.update(p, change)
	if ok then
		for try = 1, 3 do
			local good = pcall(function()
				store:UpdateAsync("p" .. p.UserId, function(old)
					return change(old or {})
				end)
			end)
			if good then
				return true
			end
			if Run:IsStudio() then
				break
			end
			task.wait(try)
		end
	end
	if Run:IsStudio() then
		S.memory[p.UserId] = change(S.memory[p.UserId] or {})
		return true
	end
	return false
end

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

-- Jeder Spieler hat zwei Plaetze: "game" ist seine eigene Welt, "mit" die letzte, in der er bei Freunden mitgespielt hat.
-- Die beiden kommen sich nie in die Quere, und ein aelterer Stand ersetzt nie einen neueren derselben Welt.
-- force = Kennung der Welt, die durch "Ganz von vorn" ersetzt wird
function S.merge(old, data, uid, force)
	local slot = if data.owner == uid then "game" else "mit"
	if slot == "game" and old.game and old.game.run ~= data.run and old.game.run ~= force then
		slot = "mit" -- eine andere Fassung der eigenen Welt, bei Freunden weitergespielt: die eigene bleibt, wie sie ist
	end
	local now = old[slot]
	if force or not now or now.run ~= data.run or now.earned <= data.earned then
		old[slot] = data
	end
	old.last = slot
	return old
end
-- Welche Welt kommt: die zuletzt gespielte. other = true nimmt die andere.
function S.pick(save, other)
	if not save then
		return nil
	end
	local first = if save.last == "mit" then "mit" else "game"
	local second = if first == "mit" then "game" else "mit"
	if other then
		return save[second]
	end
	return save[first] or save[second]
end
function S.save(p, data, force, d)
	if not ok then
		return false
	end
	local good = pcall(function()
		store:UpdateAsync("p" .. p.UserId, function(old)
			old = S.merge(old or {}, data, p.UserId, force)
			if d then
				old.carry, old.seen = d.carry, d.seen or old.seen
			end
			return old
		end)
	end)
	return good
end
return S
