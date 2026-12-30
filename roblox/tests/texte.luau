-- Jeder Schluessel, den der Code benutzt, hat einen deutschen und englischen Text
local fs = require("@lune/fs")
local X = require("../src/shared/Texts")
local C = require("../src/shared/Config")
local bad = 0
local function need(k, from) if not X.D[k] then bad += 1; print("Text fehlt: " .. k .. " (" .. from .. ")") end end
for k, e in X.D do if #e ~= 2 then bad += 1; print("nicht zweisprachig: " .. k) end
	local a, b = select(2, e[1]:gsub("%%[sd]", "")), select(2, e[2]:gsub("%%[sd]", "")); if a ~= b then bad += 1; print("Platzhalter: " .. k) end end
for _, m in C.MATS do need(m.id, "MATS") end
for _, list in { C.TECH, C.SHOP, C.UPS, C.BUILD } do for _, e in list do need(e.id, "Name"); need(e.id .. "_d", "Beschreibung") end end
for _, p in C.PARTS do need("p_" .. p.id, "PARTS"); need("p_" .. p.id .. "_d", "PARTS") end
for _, dir in { "src/client", "src/server", "src/shared" } do for _, f in fs.readDir(dir) do
	local s = fs.readFile(dir .. "/" .. f)
	for _, pat in { 'X%.t%("([%w_]+)"', 'tell%(p, "([%w_]+)"', ':say%("([%w_]+)"', 'T%("([%w_]+)"' } do for k in s:gmatch(pat) do if not k:match("_$") and k ~= "braucht" and k ~= "row" and not k:match("^bau$") then need(k, f) end end end
end end
print(if bad == 0 then "Texte vollstaendig" else bad .. " Fehler"); if bad > 0 then error("Texte") end
