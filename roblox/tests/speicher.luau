-- Prueft, dass beim Speichern nie ein weiterer Stand durch einen aelteren ersetzt wird
local src = require("@lune/fs").readFile("src/server/Speicher.luau")
local body = src:sub(src:find("function S.merge", 1, true), src:find("function S.save", 1, true) - 1)
local S = require("@lune/luau").load("local S = {}\n" .. body .. "\nreturn S")()
local function w(run, e) return { run = run, earned = e } end
local o = S.merge({ game = w(1, 1e6) }, w(1, 1e5)); assert(o.game.earned == 1e6 and #o.other == 0, "aelter ersetzt neuer")
o = S.merge(o, w(2, 5e6)); assert(o.game.run == 2 and o.other[1].run == 1 and o.other[1].earned == 1e6, "eigene Welt behalten")
o = S.merge(o, w(1, 9e6)); assert(o.game.run == 1 and o.other[1].run == 2 and #o.other == 1, "Reihenfolge")
o = S.merge(o, w(3, 10)); o = S.merge(o, w(4, 20)); assert(#o.other == 2 and o.other[2].run == 4, "hoechstens drei")
o = S.merge(o, w(5, 0), true); assert(o.game.run == 5 and not o.other, "von vorn"); assert(S.merge({}, w(1, 0)).game.run == 1, "leer")
print("Speicherregeln in Ordnung")
