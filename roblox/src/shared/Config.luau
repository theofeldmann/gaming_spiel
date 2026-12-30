--!strict
-- Alle Zahlen des Spiels: Preise, Mengen, Zeiten. Nur hier etwas aendern.
local C = {}

-- ---- Die Erde ----
C.CELL = 4 -- Studs je Feld
C.DEPTH = 48 -- so dick ist die Schale, die man abgraebt. Darunter gluehen Kern und Meer
C.SIDE = { 180, 215, 245, 270 } -- Radius des Planeten in Studs bei 1, 2, 3, 4 Spielern
C.CAP = 0.7 -- so viel vom Radius ist Land, auf dem man graben kann. Weiter aussen ist Meer
C.LAYERS = { -- Unterkante der Schicht, Material, noetige Werkzeugstufe, Kilo je Stud Tiefe und Feld
	{ to = 8, mat = "erde", tier = 1, kg = 0.9 },
	{ to = 16, mat = "lehm", tier = 2, kg = 1.5 },
	{ to = 32, mat = "stein", tier = 3, kg = 4.4 },
	{ to = 48, mat = "tief", tier = 4, kg = 13 },
}
C.REST = 0.02 -- unter 2 % saugt die Station den Rest ein
C.NEXT_BONUS = 0.25 -- jede weitere Erde bringt so viel mehr Geld
C.NEXT_DENSE = 1.5 -- und ist so viel schwerer
C.HOUSE = { size = 5, i = 20, depth = 8, money = 2500 } -- Gartenhaus: Felder, Abstand, Tiefe rundherum

-- ---- Materialien: Geld je Kilo beim Verkaufen, Farbe, Aussehen auf dem Band ----
C.MATS = {
	{ id = "erde", price = 1, color = "7a4a2e", look = "kapsel_erde", baked = true },
	{ id = "lehm", price = 2, color = "c8733f", look = "kapsel_lehm", baked = true },
	{ id = "stein", price = 4, color = "8b8e98", look = "kapsel_stein", baked = true },
	{ id = "tief", price = 7, color = "4c4a66", look = "kapsel_tief", baked = true },
	{ id = "kohle", price = 8, color = "26262c", look = "kapsel_kohle", baked = true },
	{ id = "kupfererz", price = 12, color = "b8683c", look = "kapsel_kupfererz", baked = true },
	{ id = "eisenerz", price = 15, color = "a08a86", look = "kapsel_eisenerz", baked = true },
	{ id = "golderz", price = 40, color = "d9a530", look = "kapsel_golderz", baked = true },
	{ id = "diamant", price = 100, color = "8fe6ff", look = "edelstein", shine = true },
	{ id = "sand", price = 2, color = "e3c98f", look = "kapsel_sand", baked = true },
	{ id = "kies", price = 8, color = "a5a6ac", look = "kapsel_kies", baked = true },
	{ id = "ziegel", price = 7, color = "bf4f3a", look = "block_ziegel", baked = true },
	{ id = "beton", price = 26, color = "c0c1c6", look = "block_beton", baked = true },
	{ id = "glas", price = 9, color = "9fd8e8", look = "block_glas", baked = true, shine = true },
	{ id = "kupfer", price = 26, color = "d97a45", look = "block_kupfer", baked = true, metal = true },
	{ id = "eisen", price = 32, color = "c6cad2", look = "block_eisen", baked = true, metal = true },
	{ id = "gold", price = 90, color = "ffc83c", look = "block_gold", baked = true, metal = true },
	{ id = "stahl", price = 58, color = "777d8a", look = "block_stahl", baked = true, metal = true },
	{ id = "kupferblech", price = 48, color = "e08a55", look = "block_kupferblech", baked = true, metal = true },
	{ id = "eisenblech", price = 58, color = "d6dae2", look = "block_eisenblech", baked = true, metal = true },
	{ id = "traeger", price = 105, color = "8a92a3", look = "block_traeger", baked = true, metal = true },
	{ id = "ring", price = 190, color = "ffd35c", look = "block_ring", baked = true, metal = true },
	{ id = "krone", price = 460, color = "ffc83c", look = "krone", baked = true },
}

-- ---- Werkzeuge: units = Kilo je Stich, ore = Kilo Erz je Schlag, wide = Radius in Feldern ----
C.TOOLS = {
	{ id = "loeffel", units = 1.2, time = 0.38, tier = 1, wide = 0, ore = 0 },
	{ id = "spaten", units = 6, time = 0.55, tier = 2, wide = 1, ore = 0 },
	{ id = "spitzhacke", units = 5, time = 0.42, tier = 3, wide = 0, ore = 2 },
	{ id = "hammer", units = 4.5, time = 0.18, tier = 3, wide = 1, ore = 1.5 },
	{ id = "bohrer", units = 7, time = 0.15, tier = 4, wide = 1, ore = 3 },
	{ id = "sternenspaten", units = 18, time = 0.42, tier = 4, wide = 1, ore = 5 }, -- aus dem All
	{ id = "laser", units = 11, time = 0.12, tier = 4, wide = 2, ore = 4, far = 26 }, -- reicht viel weiter
	{ id = "minibagger", units = 40, time = 0.7, tier = 3, wide = 2, ore = 6, car = true },
	{ id = "bagger", units = 150, time = 0.8, tier = 4, wide = 3, ore = 20, car = true },
	{ id = "schaufelrad", units = 80, time = 0.2, tier = 4, wide = 4, ore = 12, car = true },
	{ id = "titan", units = 170, time = 0.3, tier = 4, wide = 6, ore = 60, car = true },
}
-- Zu hart gibt es nur am Anfang. Spaeter geht es mit schwachem Werkzeug langsam weiter, damit nie alles stillsteht.
C.SLOW = { from = 3, hand = 0.25, robot = 0.4 }
C.REACH = 15 -- Studs, so weit reicht der Arm
C.CAR = { -- Fahrzeuge: Platz, Tempo, Hoehe des Sitzes, Reichweite, seitlicher Versatz
	minibagger = { room = 300, speed = 24, seat = 4.6, reach = 22, side = 0 },
	bagger = { room = 1200, speed = 21, seat = 6.6, reach = 30, side = 2.6 },
	schaufelrad = { room = 5000, speed = 19, seat = 11, reach = 42, side = 3.6 },
	titan = { room = 30000, speed = 34, seat = 27, reach = 70, side = 0, fly = true }, -- Riesenroboter mit Raketen unter den Fuessen
}
C.CARRY = { haende = 12, sack = 30, karre = 110 }
C.WALK = 18
C.JUMP = 42
C.JUMP_BOOTS = 78
C.ROCKET = { time = 3.4, push = 46 } -- Jetpack: Sekunden Schub, Steigtempo. Reicht auch vom Grund der Grube bis nach oben

-- ---- Kapseln: Gegrabenes springt als Kapsel heraus und wird mit dem Besen eingefegt ----
C.POD = { reach = 8, car = 14, wait = 0.7, max = 90, heap = 2 } -- Fegeradius zu Fuss und im Fahrzeug, Wartezeit, hoechste Zahl, so viele Ladungen duerfen liegen
C.AUTO = { every = 0.9, units = 5, wide = 1, reach = 3 } -- automatischer Spaten: Sekunden je Stich, Kilo, Radius, wie weit er von selbst geht (Felder)
C.DRONE = 12 -- Sekunden, bis die Drohne den naechsten vollen Rucksack abholt
C.MAGNET = 2.5 -- so viel weiter reicht der Magnet
C.MINI = { -- kleine Helfer: Tempo in Studs je Sekunde, Ladung, graebt selbst so viel Kilo
	mini_fahr = { speed = 24, load = 30, dig = 4, tier = 2 },
	mini_flug = { speed = 40, load = 60, dig = 9, tier = 3 },
}

-- ---- Schwierigkeit: Startgeld, Preise, wie schwer die Erde ist ----
C.DIFF = {
	{ id = "leicht", money = 0, price = 1.3, dense = 0.75 },
	{ id = "mittel", money = 0, price = 1, dense = 1 },
	{ id = "schwer", money = 0, price = 0.8, dense = 1.5 },
	{ id = "sehrschwer", money = 3000, price = 0.6, dense = 2.2 },
}

-- ---- Belohnungen: pts = Geldpunkte (siehe C.PACK), boost = Minuten doppeltes Geld, boom = Boeller ----
-- ---- Schatztruhen: von/bis Tiefe, Anteil, Geldpunkte, Material in Kilo ----
C.CHESTS = {
	{ from = 2, to = 14, part = 0.5, pts = 1, mats = { kohle = 8, kupfererz = 6 } },
	{ from = 14, to = 30, part = 0.32, pts = 2.5, mats = { eisen = 10, golderz = 8 } },
	{ from = 30, to = 45, part = 0.18, pts = 6, mats = { gold = 15, diamant = 8, krone = 2 } },
}
C.RAIN = 2 -- Sorte der gekauften und geschenkten Truhen
C.CHEST_SHARE = 0.007 -- so viele Felder haben eine Truhe
C.CHEST_FIRST = { i = 5, k = 5, at = 0.7 } -- die erste liegt immer hier, dorthin fuehrt das Tutorial
C.PACK = { base = 250, part = 0.02 } -- ein Punkt ist so viel Geld oder dieser Teil von allem, was ihr je verdient habt
C.GOALS = {
	{ id = "z_tutor", mark = "tutor", pts = 0.5 },
	{ id = "z_truhe", mark = "truhe", pts = 1 },
	{ id = "z_fabrik", mark = "fabrik_geld", pts = 2 },
	{ id = "z_1", at = 0.01, pts = 1 },
	{ id = "z_10", at = 0.10, pts = 2, boom = 5 },
	{ id = "z_25", at = 0.25, pts = 3, boost = 5 },
	{ id = "z_50", at = 0.50, pts = 5, boost = 5 },
	{ id = "z_90", at = 0.90, pts = 6 },
	{ id = "z_100", at = 1, pts = 10 },
}
C.DAILY = { { pts = 1 }, { pts = 2 }, { boom = 5 }, { pts = 3 }, { boost = 10 }, { pts = 5 }, { pts = 8, boost = 20 } }

-- ---- Robux-Shop. nr = Nummer aus dem Creator Hub (Monetarisierung). Solange dort 0 steht, ist der Artikel im echten Spiel unsichtbar. ----
C.ROBUX = {
	{ id = "p_start", pass = true, robux = 179, nr = 2135808333, icon = "🎁", gives = { "p_sack", "p_tempo" } }, -- Paesse kauft man einmal, sie gelten fuer immer
	{ id = "p_doppelt", pass = true, robux = 249, nr = 2135110241, icon = "💰" },
	{ id = "p_auto", pass = true, robux = 249, nr = 2135680692, icon = "🛸" },
	{ id = "p_sack", pass = true, robux = 129, nr = 2135668665, icon = "🎒" },
	{ id = "p_tempo", pass = true, robux = 119, nr = 2135728774, icon = "⚡" },
	{ id = "p_stern", pass = true, robux = 199, nr = 2135211818, icon = "🌠" },
	{ id = "p_kompass", pass = true, robux = 99, nr = 2135549161, icon = "🧭" },
	{ id = "p_motor", pass = true, robux = 99, nr = 2135156015, icon = "🏎️" },
	{ id = "p_vip", pass = true, robux = 99, nr = 2135218057, icon = "👑" },
	{ id = "k_werkzeug", robux = 59, nr = 3756511360, tool = true, icon = "⛏️" }, -- Entwicklerprodukte kauft man beliebig oft
	{ id = "k_schatz", robux = 49, nr = 3756511648, chest = 5, icon = "🗝️" },
	{ id = "k_mini", robux = 79, nr = 3756511813, mini = true, icon = "🤖" },
	{ id = "k_geld1", robux = 29, nr = 3756512175, pts = 4, icon = "💵" },
	{ id = "k_geld2", robux = 99, nr = 3756512275, pts = 16, icon = "💼" },
	{ id = "k_geld3", robux = 299, nr = 3756512400, pts = 60, icon = "🏦" },
	{ id = "k_boost", robux = 49, nr = 3756512528, boost = 30, icon = "🚀" },
	{ id = "k_boeller", robux = 19, nr = 3756512626, boom = 20, icon = "🧨" },
}

-- ---- Boeller ----
C.GIFT = { minis = 3, mini = 12, tool = 9 } -- gekauftes Mini-Ufo oder Werkzeug, obwohl schon alles da ist: dafuer Geld
C.AUTOSELL = 60 -- Auto-Verkauf: ab halb vollem Rucksack oder so vielen Kilo; weniger kann man noch selbst wegtragen
C.BOOM = { rest = 4, throw = 17, count = 5, price = 30, wide = 3, deep = 5, fuse = 1.5, ore = 12, mega = 1.7 }

-- ---- Erzadern: von/bis Tiefe, Anteil, Kilo je Ader ----
C.ORES = {
	{ mat = "kohle", from = 4, to = 30, part = 0.30, kg = 24 },
	{ mat = "kupfererz", from = 6, to = 32, part = 0.27, kg = 24 },
	{ mat = "eisenerz", from = 14, to = 44, part = 0.24, kg = 26 },
	{ mat = "golderz", from = 24, to = 46, part = 0.13, kg = 24 },
	{ mat = "diamant", from = 32, to = 46, part = 0.06, kg = 15 },
}
C.ORE_SHARE = 0.028 -- so viele Felder haben eine Ader

-- ---- Skilltree: x und y = Platz, kind: buy = sofort ausgeruestet, build = danach baubar, up = danach Upgrades, now = wirkt sofort ----
C.TECH = {
	{ id = "sack", x = 0, y = 1, cost = 10, after = {}, kind = "buy" },
	{ id = "spaten", x = 0, y = 0, cost = 45, after = { "sack" }, kind = "buy" },
	{ id = "spitzhacke", x = 1, y = 0, cost = 260, after = { "spaten" }, kind = "buy" },
	{ id = "boeller", x = 2, y = 0, cost = 260, after = { "spitzhacke" }, kind = "buy" },
	{ id = "hammer", x = 3, y = 0, cost = 3200, after = { "boeller" }, kind = "buy" },
	{ id = "bohrer", x = 4, y = 0, cost = 80000, after = { "hammer" }, kind = "buy" },
	{ id = "karre", x = 1, y = 1, cost = 220, after = { "sack" }, kind = "buy" },
	{ id = "stiefel", x = 2, y = 1, cost = 390, after = { "karre" }, kind = "buy" },
	{ id = "rakete", x = 3, y = 1, cost = 1150, after = { "stiefel" }, kind = "buy" },
	{ id = "minibagger", x = 4, y = 1, cost = 21000, after = { "hammer" }, kind = "buy" },
	{ id = "bagger", x = 5, y = 1, cost = 240000, after = { "minibagger", "bohrer" }, kind = "buy" },
	{ id = "schaufelrad", x = 6, y = 1, cost = 2200000, after = { "bagger" }, kind = "buy" },
	{ id = "band", x = 1, y = 2, cost = 90, after = { "karre" }, kind = "build" },
	{ id = "presse", x = 2, y = 2, cost = 150, after = { "band" }, kind = "build" },
	{ id = "trenner", x = 3, y = 2, cost = 350, after = { "presse", "spitzhacke" }, kind = "build" },
	{ id = "brecher", x = 4, y = 2, cost = 1500, after = { "trenner" }, kind = "build" },
	{ id = "mischer", x = 5, y = 2, cost = 5000, after = { "brecher" }, kind = "build" },
	{ id = "ofen", x = 3, y = 3, cost = 1000, after = { "trenner" }, kind = "build" },
	{ id = "walzwerk", x = 4, y = 3, cost = 12000, after = { "ofen" }, kind = "build" },
	{ id = "schmiede", x = 5, y = 3, cost = 70000, after = { "walzwerk" }, kind = "build" },
	{ id = "mk2", x = 6, y = 2, cost = 35000, after = { "mischer" }, kind = "now" },
	{ id = "mk3", x = 6, y = 3, cost = 500000, after = { "mk2", "schmiede" }, kind = "now" },
	{ id = "verteiler", x = 1, y = 3, cost = 120, after = { "band" }, kind = "build" },
	{ id = "sortierer", x = 2, y = 3, cost = 250, after = { "verteiler" }, kind = "build" },
	{ id = "mini_fahr", x = 0, y = 4, cost = 520, after = { "karre" }, kind = "buy" },
	{ id = "mini_flug", x = 1, y = 4, cost = 3400, after = { "mini_fahr" }, kind = "buy" },
	{ id = "roboter1", x = 2, y = 4, cost = 500, after = { "band" }, kind = "build" },
	{ id = "windrad", x = 3, y = 4, cost = 200, after = { "roboter1" }, kind = "build" },
	{ id = "roboter2", x = 4, y = 4, cost = 9000, after = { "windrad", "ofen" }, kind = "build" },
	{ id = "roboter3", x = 5, y = 4, cost = 120000, after = { "roboter2" }, kind = "build" },
	{ id = "u_handel", x = 0, y = 5, cost = 250, after = { "karre" }, kind = "up" },
	{ id = "u_fabrik", x = 1, y = 5, cost = 700, after = { "roboter1" }, kind = "up" },
	{ id = "titan", x = 6, y = 0, cost = 3000000, after = { "schaufelrad" }, kind = "buy" },
}

-- ---- Laden ----
-- frei = braucht keinen Skilltree. Was aus dem Skilltree kommt, hat man sofort; hier gibt es davon nur weitere Stuecke.
C.SHOP = {
	{ id = "magnet", price = 600, frei = true },
	{ id = "detektor", price = 900, frei = true },
	{ id = "autospaten", price = 1500, max = 3, grow = 3, frei = true },
	{ id = "drohne", price = 5000, frei = true },
	{ id = "sternenspaten", price = 45000, frei = true },
	{ id = "superboeller", price = 15000, after = "boeller" },
	{ id = "laser", price = 350000, frei = true },
	{ id = "nachschub", price = 40, after = "boeller", again = true },
	{ id = "mini_fahr", price = 400, max = 3, robot = true },
	{ id = "mini_flug", price = 2500, max = 3, robot = true },
	{ id = "minibagger", price = 16000, max = 4 },
	{ id = "bagger", price = 180000, max = 4 },
	{ id = "schaufelrad", price = 2500000, max = 2 },
}

-- ---- Upgrades: Preis der Stufe = cost * grow hoch Stufe, step = Wirkung je Stufe ----
C.UPS = {
	{ id = "kraft", figur = true, cost = 80, grow = 2.2, max = 8, step = 0.25 },
	{ id = "tempo", figur = true, cost = 100, grow = 1.95, max = 5, step = 0.09 },
	{ id = "breite", figur = true, cost = 900, grow = 2.6, max = 3, step = 1 },
	{ id = "arm", figur = true, cost = 150, grow = 1.9, max = 3, step = 5 },
	{ id = "platz", figur = true, cost = 90, grow = 2.2, max = 8, step = 0.35 },
	{ id = "beine", figur = true, cost = 80, grow = 1.9, max = 5, step = 0.08 },
	{ id = "besen", figur = true, cost = 60, grow = 2.0, max = 5, step = 0.3 },
	{ id = "schub", figur = true, cost = 400, grow = 2.0, max = 4, step = 0.35 },
	{ id = "preis", tech = "u_handel", cost = 350, grow = 2.3, max = 8, step = 0.06 },
	{ id = "rabatt", tech = "u_handel", cost = 300, grow = 2.2, max = 5, step = 0.05 },
	{ id = "bandtempo", tech = "u_fabrik", cost = 500, grow = 2.0, max = 5, step = 0.35 },
	{ id = "maschinen", tech = "u_fabrik", cost = 900, grow = 2.2, max = 8, step = 0.20 },
	{ id = "roboter", tech = "u_fabrik", cost = 1000, grow = 2.2, max = 8, step = 0.25 },
}

-- ---- Fabrik ----
C.TILE = 6 -- Studs je Bauplatz
C.METER = 2 -- ein Bauplatz sind zwei Meter, so rechnet das Foerderband
C.DECK = { w = 28, h = 26, x = 50 } -- Bauplaetze und Abstand zur Grube
C.DECK_Y = 0.4 -- Hoehe des Fabrikbodens
C.CRATE = 5 -- Kilo je Kiste
C.BELT = 1.4 -- Bauplaetze je Sekunde
C.POWER = 6 -- so viel Strom liefert die Zentrale
C.ROOM = 30 -- so viel je Zutat passt in eine Maschine
C.INTAKE = 3000 -- so viel passt in einen Einwurf
C.MAX_ROBOTS = 40
C.ROBOT_GROW = 1.3 -- jeder weitere Roboter derselben Art kostet so viel mehr
C.MK = { -- Stufen der Maschinen: Tempo, Preis als Vielfaches des Grundpreises, Farbe
	{ speed = 1, cost = 0 },
	{ speed = 2.5, cost = 3 },
	{ speed = 6, cost = 12 },
}
C.BUILD = {
	{ id = "band", price = 6, tech = "band", model = "band" },
	{ id = "einwurf", price = 60, tech = "band", model = "einwurf" },
	{ id = "rampe", price = 60, tech = "band", model = "rampe" },
	{ id = "verteiler", price = 40, tech = "verteiler", model = "verteiler" },
	{ id = "zusammen", price = 40, tech = "verteiler", model = "zusammen" },
	{ id = "sortierer", price = 80, tech = "sortierer", model = "sortierer" },
	{ id = "presse", price = 250, tech = "presse", model = "presse", power = 1, time = 3, make = { { ["in"] = { lehm = 10 }, out = { ziegel = 5 } } } },
	{
		id = "trenner", price = 600, tech = "trenner", model = "aufteiler", power = 2, time = 3,
		make = {
			{ ["in"] = { tief = 10 }, out = { kies = 3, eisenerz = 3, golderz = 2, kohle = 1.5, diamant = 0.5 } },
			{ ["in"] = { stein = 10 }, out = { kies = 5.5, sand = 1.5, eisenerz = 1.4, kupfererz = 0.8, kohle = 0.6, golderz = 0.2 } },
			{ ["in"] = { erde = 10 }, out = { sand = 5, lehm = 3, kies = 1, kohle = 0.6, kupfererz = 0.4 } },
		},
	},
	{ id = "brecher", price = 1500, tech = "brecher", model = "brecher", power = 2, time = 3, make = { { ["in"] = { stein = 10 }, out = { kies = 10 } } } },
	{ id = "mischer", price = 4000, tech = "mischer", model = "mischer", power = 2, time = 4, make = { { ["in"] = { sand = 5, kies = 5 }, out = { beton = 5 } } } },
	{
		id = "ofen", price = 2000, tech = "ofen", model = "ofen", power = 2, time = 4,
		make = {
			{ ["in"] = { golderz = 5 }, out = { gold = 5 } },
			{ ["in"] = { eisenerz = 5, kohle = 5 }, out = { stahl = 5 } },
			{ ["in"] = { eisenerz = 5 }, out = { eisen = 5 } },
			{ ["in"] = { kupfererz = 5 }, out = { kupfer = 5 } },
			{ ["in"] = { sand = 5 }, out = { glas = 5 } },
		},
	},
	{
		id = "walzwerk", price = 12000, tech = "walzwerk", model = "walzwerk", power = 3, time = 4,
		make = {
			{ ["in"] = { stahl = 5 }, out = { traeger = 5 } },
			{ ["in"] = { eisen = 5 }, out = { eisenblech = 5 } },
			{ ["in"] = { kupfer = 5 }, out = { kupferblech = 5 } },
		},
	},
	{
		id = "schmiede", price = 60000, tech = "schmiede", model = "schmiede", power = 3, time = 5,
		make = {
			{ ["in"] = { gold = 5, diamant = 5 }, out = { krone = 5 } },
			{ ["in"] = { gold = 5 }, out = { ring = 5 } },
		},
	},
	{ id = "roboter1", price = 800, tech = "roboter1", model = "dock", power = 1, rate = 2.5, load = 50, tier = 2, wide = 1 },
	{ id = "roboter2", price = 8000, tech = "roboter2", model = "dock2", power = 2, rate = 4, load = 60, tier = 4, wide = 0, ore = true },
	{ id = "roboter3", price = 90000, tech = "roboter3", model = "dock2", power = 4, rate = 30, load = 400, tier = 4, wide = 2 },
	{ id = "windrad", price = 300, tech = "windrad", model = "windrad", power = -6 },
}
C.ROBOT_WAY = 3 -- Sekunden je Weg zwischen Station und Grube

-- ---- Raumstation: Teile der Reihe nach ----
C.PARTS = {
	{ id = "antenne", need = { erde = 40 } },
	{ id = "boden", need = { erde = 200, lehm = 150 } },
	{ id = "dach", need = { stein = 300, ziegel = 200 } },
	{ id = "tuer", need = { eisen = 80, kies = 400 } },
	{ id = "huelle", need = { stahl = 300, beton = 400, glas = 200 } },
	{ id = "ring", need = { traeger = 600, gold = 300, krone = 50 } },
}
C.BONUS = { boden = 0.10, tuer = 0.25, huelle = 0.50, ring = 0.50 } -- Preise, Maschinen, Roboter, Preise

-- ---- Bestellungen ----
C.ORDER = { first = 10, pause = 50, factor = 2 }
C.TREE_MONEY = 6

-- ---- Speichern ----
C.SAVE_EVERY = 120
C.STORE = "StealTheEarth_1"

-- ---- Orte auf dem Streifen zwischen Grube und Fabrik ----
C.SPOT = {
	start = { 24, 0 }, zentrale = { 25, -70 }, verkauf = { 14, -20 }, station = { 34, -20 }, -- x, z
	dinge = { 9, -44 }, maschinen = { 24, -44 }, figur = { 39, -44 }, -- die drei Laeden
	lobby = { 0, 700, 2600 }, -- Treffpunkt, weit weg am Himmel
	holen = { 40, 18 }, parken = { { 24, 28 }, { 24, 52 }, { 24, 76 }, { 24, -93 } },
	himmel = { 40, 210, -330 },
}

-- ---- Nachschlagen ----
C.price = {} :: { [string]: number }
C.mat = {} :: { [string]: any }
C.matAt = {} :: { [string]: number }
for i, m in C.MATS do
	C.price[m.id], C.mat[m.id], C.matAt[m.id] = m.price, m, i
end
local function index(list: { any }): { [string]: any }
	local t = {}
	for _, v in list do
		t[v.id] = v
	end
	return t
end
C.diff, C.robux, C.goal = index(C.DIFF), index(C.ROBUX), index(C.GOALS)
C.tool, C.tech, C.shop, C.up, C.build = index(C.TOOLS), index(C.TECH), index(C.SHOP), index(C.UPS), index(C.BUILD)
return C
