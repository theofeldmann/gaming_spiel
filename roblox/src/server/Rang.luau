--!nonstrict
-- Rangliste: die schnellsten Zeiten fuer eine ganze Erde, je Schwierigkeit. Laeufe mit Robux-Hilfe haben eine eigene Liste.
local Store = game:GetService("DataStoreService")
local Run = game:GetService("RunService")
local Players = game:GetService("Players")
local R = { memory = {}, names = {} }
local cache = {}
local function name(diff, plus)
	return "Zeit_" .. diff .. (if plus then "_plus" else "_frei") .. (if Run:IsStudio() then "_Studio" else "")
end
local function store(diff, plus)
	local ok, s = pcall(function()
		return Store:GetOrderedDataStore(name(diff, plus))
	end)
	return if ok then s else nil
end
function R.submit(diff, plus, uid, seconds)
	seconds = math.max(1, math.floor(seconds))
	local s = store(diff, plus)
	local good = s ~= nil and uid > 0 and pcall(function()
		s:UpdateAsync(tostring(uid), function(old)
			return if old and old <= seconds then old else seconds
		end)
	end)
	if not good then -- ohne Speicher nur fuer diesen Server
		local m = R.memory[name(diff, plus)] or {}
		R.memory[name(diff, plus)] = m
		m[uid] = math.min(m[uid] or 1e9, seconds)
	end
	cache[name(diff, plus)] = nil
end
local function who(uid)
	if not R.names[uid] then
		local p = Players:GetPlayerByUserId(uid)
		local ok, n = pcall(function()
			return if p then p.Name else Players:GetNameFromUserIdAsync(uid)
		end)
		R.names[uid] = if ok then n else "?"
	end
	return R.names[uid]
end
-- Die besten zehn: { { Name, Sekunden } }
function R.top(diff, plus)
	local k = name(diff, plus)
	local c = cache[k]
	if c and os.clock() - c.t < 90 then
		return c.list
	end
	local list = {}
	local s = store(diff, plus)
	if s then
		pcall(function()
			for _, e in s:GetSortedAsync(true, 10):GetCurrentPage() do
				table.insert(list, { who(tonumber(e.key)), e.value })
			end
		end)
	end
	for uid, v in R.memory[k] or {} do
		table.insert(list, { who(uid), v })
	end
	table.sort(list, function(a, b)
		return a[2] < b[2]
	end)
	cache[k] = { t = os.clock(), list = list }
	return list
end
return R
