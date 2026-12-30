--!nonstrict
-- Kapseln auf dem Boden und die kleinen Helfer. Gegrabenes springt als Kapsel heraus, wer daran vorbeilaeuft, fegt sie ein.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local G = require(RS.Shared.Game)
local K = { pods = {}, count = 0, mass = 0, minis = {} }
local nextId, new, gone = 0, {}, {}
local HATCH = Vector3.new(C.SPOT.verkauf[1], 4, C.SPOT.verkauf[2] + 6)

local function row(id, e)
	return { id, C.matAt[e.m], math.round(e.n * 10) / 10, math.round(e.x * 10) / 10, math.round(e.y * 10) / 10, math.round(e.z * 10) / 10 }
end
function K.all()
	local out = {}
	for id, e in K.pods do
		table.insert(out, row(id, e))
	end
	return out
end

-- got = Material -> Kilo, pos = wo gegraben wurde, to = Spieler, zu dem es ein Stueck hinspringt
function K.add(pos, got, to, rest) -- rest = so viele Sekunden bleibt es liegen, bevor es jemand einsammeln kann
	for m, n in got do
		if n > 0.001 then
			local dir = if to then (to - pos) * Vector3.new(1, 0, 1) else Vector3.zero
			dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.zero
			local at = pos + dir * (1.5 + math.random() * 3) + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 5
			local best, near = nil, if K.count >= C.POD.max then 1e9 else 2.5
			for id, e in K.pods do
				local d = math.abs(e.x - at.X) + math.abs(e.z - at.Z)
				if e.m == m and d < near and not rest then
					best, near = id, d
				end
			end
			if best then
				K.pods[best].n += n
				new[best] = true
			else
				nextId = nextId % 60000 + 1
				K.pods[nextId] = { m = m, n = n, x = at.X, y = pos.Y, z = at.Z, t = os.clock(), rest = rest and os.clock() + rest }
				K.count += 1
				new[nextId] = true
			end
			K.mass += n
		end
	end
end
local function drop(id, who)
	K.pods[id] = nil
	K.count -= 1
	new[id] = nil
	table.insert(gone, { id, who })
end
-- Bis zu room Kilo aufnehmen
local function take(id, room, carry, who)
	local e = K.pods[id]
	local n = math.min(e.n, room)
	carry[e.m] = (carry[e.m] or 0) + n
	e.n -= n
	K.mass = math.max(0, K.mass - n)
	if e.n <= 0.01 then
		drop(id, who)
	else
		new[id] = true
	end
	return n
end

-- Alles einsammeln und verkaufen: bevor gespeichert, gewechselt oder gegangen wird, damit nie etwas verloren geht
function K.clear(g)
	for id, e in K.pods do
		if g then
			g:sell(e.m, e.n)
		end
		table.insert(gone, { id, 0 })
	end
	for _, r in K.minis do
		for m, n in r.load do
			if g then
				g:sell(m, n)
			end
		end
		r.load, r.sum, r.goal = {}, 0, nil
	end
	K.pods, K.count, K.mass, new = {}, 0, 0, {}
end

-- Was alles Herumliegende beim Verkaufen braechte
function K.value(g)
	local v = 0
	for _, e in K.pods do
		v += e.n * g:price(e.m)
	end
	for _, r in K.minis do
		for m, n in r.load do
			v += n * g:price(m)
		end
	end
	return v
end

-- Ein Spieler fegt. Gibt zurueck, wie viel dazukam.
function K.sweep(root, radius, room, carry, uid)
	local sum, now = 0, os.clock()
	local p = root.Position
	for id, e in K.pods do
		if room - sum <= 0.01 then
			break
		end
		if now - e.t > C.POD.wait and now > (e.rest or 0) and (Vector3.new(e.x, 0, e.z) - Vector3.new(p.X, 0, p.Z)).Magnitude < radius and math.abs(e.y - p.Y) < 60 then
			sum += take(id, room - sum, carry, uid)
		end
	end
	return sum
end

-- ---------- Kleine Helfer ----------
local function helpers(g)
	local n = 0
	for _, id in { "mini_fahr", "mini_flug" } do
		for nr = 1, g.own[id] or 0 do
			n += 1
			local r = K.minis[n]
			if not r or r.id ~= id then
				K.minis[n] = { id = id, nr = nr, x = HATCH.X + n * 3, y = 2, z = HATCH.Z, load = {}, sum = 0, wait = 0 }
			end
		end
	end
	for i = n + 1, #K.minis do
		K.minis[i] = nil
	end
end
function K.step(g, dt)
	helpers(g)
	local power = 1 + g:effect("roboter")
	for i, r in K.minis do
		local d = C.MINI[r.id]
		local e = r.goal and K.pods[r.goal]
		if r.goal and not e then
			r.goal = nil
		end
		local to, near = nil, 2
		if r.sum >= d.load * power - 0.1 or (r.sum > 0 and not r.goal and r.idle) then
			to, near = HATCH, 5
		elseif r.goal then
			to = Vector3.new(e.x, 0, e.z)
		elseif r.dig then
			local x, z = G.pos(r.dig)
			to = Vector3.new(x, 0, z)
		end
		if not to then
			r.wait -= dt
			if r.wait <= 0 then
				-- naechste freie Kapsel suchen
				local best, far = nil, 1e9
				for id, q in K.pods do
					local v = (q.x - r.x) ^ 2 + (q.z - r.z) ^ 2
					if v < far and os.clock() > (q.rest or 0) then
						local free = true
						for _, o in K.minis do
							free = free and (o == r or o.goal ~= id)
						end
						if free then
							best, far = id, v
						end
					end
				end
				r.goal, r.wait = best, 0.4
				r.idle = best == nil
				if not best and r.sum == 0 then
					r.dig = g:findCell(d.tier) -- nichts zu fegen: selbst ein wenig graben
				end
			end
		else
			local v = Vector3.new(to.X - r.x, 0, to.Z - r.z)
			local go = d.speed * (0.7 + power * 0.3) * dt
			if v.Magnitude <= math.max(near, go) then
				if to == HATCH then
					for m, n in r.load do
						g:sell(m, n)
					end
					r.load, r.sum, r.idle = {}, 0, false
				elseif r.goal then
					r.sum += take(r.goal, d.load * power - r.sum, r.load, -i)
					r.goal, r.wait = nil, 0
				else
					r.wait -= dt
					if r.wait <= -1.2 then
						local got = {}
						local x, z = G.pos(r.dig)
						local y = g:ground(r.dig)
						g:digAt(r.dig, d.dig * power, d.tier, 0, got)
						K.add(Vector3.new(x, y, z), got)
						r.dig, r.wait = nil, 0.8
					end
				end
			else
				v = v.Unit * go
				r.x += v.X
				r.z += v.Z
			end
		end
	end
end

-- Was sich seit dem letzten Mal geaendert hat
function K.news()
	local a, b, c = {}, gone, {}
	for id in new do
		table.insert(a, row(id, K.pods[id]))
	end
	for i, r in K.minis do
		c[i] = { if r.id == "mini_flug" then 2 else 1, math.round(r.x * 10) / 10, math.round(r.z * 10) / 10, if r.sum > 0 then 1 else 0 }
	end
	new, gone = {}, {}
	return a, b, c
end
return K
