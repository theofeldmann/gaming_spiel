--!nonstrict
-- Robux-Kaeufe und taegliche Belohnungen. Alles landet zuerst im Postfach des Spielers und wird im Spiel eingeloest,
-- so geht auch bei einem Absturz nichts verloren und nichts wird doppelt ausgezahlt.
local Market = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local C = require(game:GetService("ReplicatedStorage").Shared.Config)
local Speicher = require(script.Parent.Speicher)
local K = { changed = function() end, post = function() end }
local DAY = 86400

-- Taegliche Belohnung: Die Reihe geht weiter, wo man aufgehoert hat, auch nach einer Pause.
function K.daily(p, d)
	local today, got = os.time() // DAY, nil
	local ok = Speicher.update(p, function(old)
		got = nil
		local t = old.tag or { n = 0, last = 0 }
		if t.last < today then
			got = t.n % #C.DAILY + 1
			old.tag = { n = t.n + 1, last = today }
			old.post = old.post or {}
			local k = "tag" .. got
			old.post[k] = (old.post[k] or 0) + (if d.pass.p_vip then 2 else 1)
			d.tag = old.tag
		end
		return old
	end)
	return if ok then got else nil
end
function K.dailyState(d)
	local t = d.tag or { n = 0, last = 0 }
	local ready = t.last < os.time() // DAY
	return { ready = ready, day = if ready then t.n % #C.DAILY + 1 else (t.n - 1) % #C.DAILY + 1 }
end

local function put(p, id)
	return Speicher.update(p, function(old)
		old.post = old.post or {}
		old.post[id] = (old.post[id] or 0) + 1
		return old
	end)
end
-- Postfach leeren und dem laufenden Spiel gutschreiben. say(Schluessel, Geld)
function K.redeem(p, g, say)
	local post
	local ok = Speicher.update(p, function(old)
		post = old.post
		old.post = nil
		return old
	end)
	if not ok or not post then
		return false
	end
	for k, n in post do
		local day = tonumber(string.match(k, "^tag(%d+)$"))
		local gift = if day then C.DAILY[day] else C.robux[k]
		if gift then
			local sum = 0
			for _ = 1, n do
				sum += g:gift(gift)
			end
			if not day then
				g.paid = true -- zaehlt fuer die Rangliste "mit Robux"
			end
			say(if day then "tag_da" else "kauf_da", if day then "tag_n" else k, sum)
		end
	end
	return true
end

-- Paesse
function K.join(p, d)
	for _, e in C.ROBUX do
		if e.pass and e.nr > 0 then
			local ok, own = pcall(function()
				return Market:UserOwnsGamePassAsync(p.UserId, e.nr)
			end)
			if ok and own then
				d.pass[e.id] = true
			end
		end
	end
	K.changed()
end
function K.setup(P)
	Market.PromptGamePassPurchaseFinished:Connect(function(p, nr, bought)
		for _, e in C.ROBUX do
			if bought and e.pass and e.nr == nr and P[p] then
				P[p].pass[e.id] = true
				K.changed()
			end
		end
	end)
	Market.ProcessReceipt = function(info)
		local later, done = Enum.ProductPurchaseDecision.NotProcessedYet, Enum.ProductPurchaseDecision.PurchaseGranted
		local item
		for _, e in C.ROBUX do
			if not e.pass and e.nr == info.ProductId then
				item = e
			end
		end
		if not item then
			return later
		end
		local p = Players:GetPlayerByUserId(info.PlayerId)
		local ok = Speicher.update({ UserId = info.PlayerId }, function(old)
			old.kauf = old.kauf or {}
			for id, t in old.kauf do -- alte Belege nach 60 Tagen wegwerfen
				if os.time() - t > 60 * DAY then
					old.kauf[id] = nil
				end
			end
			if not old.kauf[info.PurchaseId] then
				old.kauf[info.PurchaseId] = os.time()
				old.post = old.post or {}
				old.post[item.id] = (old.post[item.id] or 0) + 1
			end
			return old
		end)
		if not ok then
			return later
		end
		if p then
			task.spawn(K.post, p)
		end
		return done
	end
end
-- Nur in Roblox Studio: Kaeufe ohne Robux ausprobieren
function K.test(p, d, id)
	local e = C.robux[id]
	if not Run:IsStudio() or not e then
		return
	end
	if e.pass then
		d.pass[id] = true
		K.changed()
	elseif put(p, id) then
		K.post(p)
	end
end
return K
