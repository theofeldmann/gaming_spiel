class_name Balance
extends RefCounted
## Alle Preise, Mengen und Zeiten des Spiels stehen nur in dieser Datei.

# ---- Die Erde ----
const N := 80                        # Felder je Kante; 6 * 80 * 80 = 38.400 Felder
const RADIUS := 84.0                 # Meter
const LAYERS := 7                    # Schichten je Feld (für die Prozentzahl)
const SOIL_DEPTH := 1.0              # Meter Erde
const TOP_DEPTH := 2.0               # Meter Erde und Lehm zusammen = erste Schicht
const STONE_DEPTH := 4.0             # so tief geht es mit Presslufthammer und Bagger
const UNITS_PER_M := 20.0            # Mengeneinheiten je Meter und Feld
const EARTH_KILOTONS := 5972000000000000000   # Tonnen / 1000
const ZONE := 20                     # Gebiet = 20 x 20 Felder, zusammen 96 Gebiete
const ZONE_DONE := 0.98              # ab hier saugt die Station den Rest ein

# ---- Preise beim Hehler je Einheit ----
const MATS := ["e", "l", "s", "z", "k", "b"]   # Erde, Lehm, Stein, Ziegel, Kies, Beton
const PRICE := {"e": 1.0, "l": 2.0, "s": 4.0, "z": 7.0, "k": 9.0, "b": 24.0}

# ---- Werkzeuge ----
const TOOLS := {
	"spoon": {"units": 1.0, "time": 0.40, "depth": 1.0},
	"spade": {"units": 4.0, "time": 0.62, "depth": 2.0},
	"hammer": {"units": 2.6, "time": 0.22, "depth": 4.0},
	"digger": {"units": 26.0, "time": 0.80, "depth": 4.0, "wide": 2},
}
const BRUSH_CENTER := 0.6            # Anteil des Stichs im Feld selbst, der Rest geht an die Nachbarn
const REACH := 4.2

# ---- Tragen ----
const CAPACITY := {"pockets": 10.0, "bag": 25.0, "barrow": 100.0, "digger": 300.0}
const CAPSULE := 40.0                # Platz in der Kapsel, solange man selbst startet
const FLIGHT_TIME := 5.0
const HQ_RADIUS := 4.8               # Meter, hier wird nicht gegraben

# ---- Skilltree: erst hier mit Geld freischalten, danach kaufen, bauen oder verbessern ----
# x und y = Platz auf der Karte, kind = was danach passiert
const TECH := [
	{"id": "spade", "x": 0, "y": 0, "cost": 10.0, "after": ["bag"], "kind": "buy"},
	{"id": "cracker", "x": 1, "y": 0, "cost": 60.0, "after": ["spade"], "kind": "buy"},
	{"id": "hammer", "x": 2, "y": 0, "cost": 250.0, "after": ["cracker"], "kind": "buy"},
	{"id": "digger", "x": 4, "y": 0, "cost": 1200.0, "after": ["hammer"], "kind": "buy"},
	{"id": "drill", "x": 5, "y": 0, "cost": 0.0, "after": ["digger"], "kind": "later"},
	{"id": "bag", "x": 0, "y": 1, "cost": 0.0, "after": [], "kind": "buy"},
	{"id": "barrow", "x": 1, "y": 1, "cost": 30.0, "after": ["bag"], "kind": "buy"},
	{"id": "boots", "x": 2, "y": 1, "cost": 80.0, "after": ["barrow"], "kind": "buy"},
	{"id": "rocket", "x": 3, "y": 1, "cost": 600.0, "after": ["boots"], "kind": "buy"},
	{"id": "press", "x": 1, "y": 2, "cost": 60.0, "after": ["barrow"], "kind": "buy"},
	{"id": "belt", "x": 2, "y": 2, "cost": 120.0, "after": ["press"], "kind": "build"},
	{"id": "autopress", "x": 3, "y": 2, "cost": 200.0, "after": ["belt"], "kind": "build"},
	{"id": "crusher", "x": 4, "y": 2, "cost": 500.0, "after": ["autopress", "hammer"], "kind": "build"},
	{"id": "mixer", "x": 5, "y": 2, "cost": 1000.0, "after": ["crusher"], "kind": "build"},
	{"id": "robot1", "x": 3, "y": 3, "cost": 250.0, "after": ["belt"], "kind": "build"},
	{"id": "wind", "x": 4, "y": 3, "cost": 150.0, "after": ["robot1"], "kind": "build"},
	{"id": "robot2", "x": 5, "y": 3, "cost": 1500.0, "after": ["wind", "hammer"], "kind": "build"},
	{"id": "splitter", "x": 2, "y": 3, "cost": 100.0, "after": ["belt"], "kind": "build"},
	{"id": "sorter", "x": 1, "y": 3, "cost": 200.0, "after": ["splitter"], "kind": "build"},
	{"id": "u_dig", "x": 0, "y": 4, "cost": 40.0, "after": ["spade"], "kind": "up"},
	{"id": "u_carry", "x": 1, "y": 4, "cost": 50.0, "after": ["barrow"], "kind": "up"},
	{"id": "u_wide", "x": 2, "y": 4, "cost": 250.0, "after": ["u_dig"], "kind": "up"},
	{"id": "u_trade", "x": 3, "y": 4, "cost": 200.0, "after": ["u_carry"], "kind": "up"},
	{"id": "u_auto", "x": 4, "y": 4, "cost": 500.0, "after": ["robot1"], "kind": "up"},
]

# ---- Upgrades: Preis der Stufe = cost * grow hoch Stufe, step = Wirkung je Stufe ----
const UPGRADES := [
	{"id": "power", "tech": "u_dig", "cost": 60.0, "grow": 1.9, "max": 6, "step": 0.25},
	{"id": "speed", "tech": "u_dig", "cost": 80.0, "grow": 1.9, "max": 5, "step": 0.09},
	{"id": "room", "tech": "u_carry", "cost": 70.0, "grow": 1.9, "max": 6, "step": 0.30},
	{"id": "legs", "tech": "u_carry", "cost": 60.0, "grow": 1.8, "max": 5, "step": 0.08},
	{"id": "wide", "tech": "u_wide", "cost": 350.0, "grow": 2.1, "max": 3, "step": 0.40},
	{"id": "reach", "tech": "u_wide", "cost": 150.0, "grow": 1.9, "max": 3, "step": 0.80},
	{"id": "price", "tech": "u_trade", "cost": 220.0, "grow": 2.0, "max": 6, "step": 0.06},
	{"id": "cheap", "tech": "u_trade", "cost": 180.0, "grow": 2.0, "max": 5, "step": 0.04},
	{"id": "beltspeed", "tech": "u_auto", "cost": 250.0, "grow": 1.9, "max": 5, "step": 0.30},
	{"id": "machine", "tech": "u_auto", "cost": 400.0, "grow": 2.0, "max": 5, "step": 0.20},
	{"id": "robot", "tech": "u_auto", "cost": 450.0, "grow": 2.0, "max": 5, "step": 0.20},
]

# ---- Laden: gibt es erst, wenn es im Skilltree freigeschaltet ist ----
const SHOP := [
	{"id": "bag", "price": 25.0},
	{"id": "spade", "price": 80.0},
	{"id": "barrow", "price": 200.0},
	{"id": "press", "price": 360.0},
	{"id": "cracker", "price": 240.0},
	{"id": "refill", "price": 30.0, "after": "cracker", "repeat": true},
	{"id": "boots", "price": 350.0},
	{"id": "hammer", "price": 900.0},
	{"id": "rocket", "price": 2200.0},
	{"id": "digger", "price": 5000.0},
]

# ---- Fabrik: Preise je Stück, Strom positiv = Verbrauch ----
const BUILD_ORDER := ["belt", "packer", "ramp", "robot1", "autopress", "splitter", "sorter", "wind", "crusher", "mixer", "robot2"]
const BUILD := {
	"belt": {"price": 6.0, "tech": "belt"},
	"packer": {"price": 120.0, "tech": "belt"},
	"ramp": {"price": 120.0, "tech": "belt"},
	"splitter": {"price": 40.0, "tech": "splitter"},
	"sorter": {"price": 80.0, "tech": "sorter"},
	"autopress": {"price": 300.0, "tech": "autopress", "power": 1, "in": {"l": 10.0}, "out": {"z": 5.0}, "time": 4.0},
	"crusher": {"price": 700.0, "tech": "crusher", "power": 2, "in": {"s": 10.0}, "out": {"k": 10.0}, "time": 4.0},
	"mixer": {"price": 1600.0, "tech": "mixer", "power": 2, "in": {"k": 5.0, "l": 5.0}, "out": {"b": 5.0}, "time": 5.0},
	"robot1": {"price": 350.0, "tech": "robot1", "power": 1, "range": 1, "rate": 1.0, "depth": 2.0},
	"robot2": {"price": 2000.0, "tech": "robot2", "power": 2, "range": 2, "rate": 3.0, "depth": 4.0},
	"wind": {"price": 250.0, "tech": "wind", "power": -5},
}
const CRATE := 5.0                   # Einheiten je Kiste auf dem Band
const BELT_SPEED := 1.1              # Felder je Sekunde
const POWER_BASE := 4                # so viel Strom liefert die Zentrale
const PACKER_ROOM := 600.0
const MACHINE_ROOM := 20.0           # so viel je Zutat passt in eine Maschine
const MAX_ROBOTS := 60
const RAMP_FLIGHT := 9.0             # Sekunden zwischen zwei Kapseln der Rampe
const BUILD_REACH := 13.0

const CRACKERS_START := 5
const CRACKERS_REFILL := 5
const CRACKER_RADIUS := 3.0          # Meter
const CRACKER_DEPTH := 0.9
const CRACKER_FUSE := 1.6

# ---- Stationsteile, der Reihe nach ----
const STORE_BONUS := 0.10             # Lagerhalle: höhere Preise
const YARD_BONUS := 0.25              # Werft: schnellere Maschinen und Roboter
const PARTS := [
	{"id": "antenna", "need": {"e": 30.0}},
	{"id": "door", "need": {"e": 100.0, "l": 100.0}},
	{"id": "guest", "need": {"z": 60.0}},
	{"id": "balcony", "need": {"e": 200.0, "z": 120.0}},
	{"id": "store", "need": {"s": 200.0, "z": 250.0}},
	{"id": "yard", "need": {"k": 250.0, "z": 250.0}},
	{"id": "dome", "need": {"b": 250.0, "k": 200.0}},
]

# ---- Ziegelpresse ----
const CLAY_PER_BRICK := 2.0
const PRESS_AUTO := 3.0              # Sekunden je Ziegel von allein
const PRESS_HAND := 0.30             # Sekunden je Ziegel von Hand

# ---- Bestellungen der Hehler ----
const ORDER_FACTOR := 2.0
const ORDER_FIRST := 8.0
const ORDER_PAUSE := 45.0
const ORDERS := [
	{"id": "o1", "mat": "e", "n": 25.0, "after": ""},
	{"id": "o2", "mat": "e", "n": 40.0, "after": ""},
	{"id": "o3", "mat": "l", "n": 40.0, "after": "spade"},
	{"id": "o4", "mat": "l", "n": 60.0, "after": "spade"},
	{"id": "o5", "mat": "e", "n": 80.0, "after": "spade"},
	{"id": "o6", "mat": "z", "n": 20.0, "after": "press"},
	{"id": "o7", "mat": "l", "n": 90.0, "after": "barrow"},
	{"id": "o8", "mat": "z", "n": 35.0, "after": "press"},
	{"id": "o9", "mat": "s", "n": 80.0, "after": "hammer"},
	{"id": "o10", "mat": "z", "n": 100.0, "after": "autopress"},
	{"id": "o11", "mat": "k", "n": 80.0, "after": "crusher"},
	{"id": "o12", "mat": "b", "n": 40.0, "after": "mixer"},
]

# ---- Große Beute: das Gartenhaus ----
const HOUSE_RING := 8                # Felder rundherum, die weg müssen
const HOUSE_DEPTH := 0.85
const HOUSE_HOOKS := 4
const HOUSE_LIFT_TIME := 26.0        # Sekunden kurbeln

# ---- Bäume und Blumen ----
const TREE_MONEY := 6.0
const FLOWER_MONEY := 1.0

# ---- Laufen ----
const WALK := 5.0
const RUN := 7.5
const JUMP := 5.2
const JUMP_BOOTS := 11.0
const GRAVITY := 13.0
const EYE := 1.45
const ROCKET := 22.0                  # Schub des Raketenrucksacks
const ROCKET_TIME := 1.6              # Sekunden Flug, lädt am Boden nach
const DRIVE := 9.0                    # Minibagger
const EYE_DRIVE := 2.6

# ---- Speichern ----
const AUTOSAVE := 120.0

# ---- Grenzen für die festen Regeln 1 bis 3 (prüft tools/sim.gd) ----
const RULE_MAX_WAIT := 180.0
const RULE_NEW_FIRST_HOUR := 600.0
const RULE_HAND_SHARE := 0.25
