-- Prueft: eigene Welt und Freundeswelt getrennt, nie ersetzt ein aelterer Stand einen neueren
local src = require("@lune/fs").readFile("src/server/Speicher.luau")
local body = src:sub(src:find("function S.merge", 1, true), src:find("function S.save", 1, true) - 1)
local S = require("@lune/luau").load("local S = {}\n" .. body .. "\nreturn S")()
local function w(owner, run, e) return { owner = owner, run = run, earned = e } end
local o = S.merge({}, w(7, 1, 5000), 7); assert(o.game.earned == 5000 and S.pick(o).run == 1 and S.pick(o, true) == nil)
for r = 2, 6 do o = S.merge(o, w(9, r, r * 1e6), 7) end; assert(o.game.run == 1 and o.mit.run == 6 and S.pick(o).run == 6 and S.pick(o, true).run == 1, "eigene Welt bleibt")
o = S.merge(o, w(9, 8, 0), 7, 6); assert(o.game.earned == 5000, "von vorn beim Freund laesst die eigene in Ruhe")
o = S.merge(o, w(7, 1, 100), 7); assert(o.game.earned == 5000, "aelter ersetzt neuer"); o = S.merge(o, w(7, 1, 9000), 7); assert(o.game.earned == 9000 and S.pick(o).run == 1)
o = S.merge(o, w(7, 30, 0), 7); assert(o.game.earned == 9000 and o.mit.run == 30, "Freund hat meine Welt neu gestartet: meine bleibt")
o = S.merge(o, w(7, 31, 0), 7, 30); assert(o.game.earned == 9000 and o.mit.run == 31, "Neustart der Freundesfassung"); o = S.merge(o, w(7, 20, 0), 7, 1); assert(o.game.run == 20, "eigener Neustart"); o = S.merge(o, w(7, 20, 9e6), 7); o = S.merge(o, w(7, 1, 10), 7); assert(o.game.earned == 9e6 and o.mit.run == 1, "alte Fassung beim Freund ersetzt meine neue nicht")
print("Speicherregeln in Ordnung")
