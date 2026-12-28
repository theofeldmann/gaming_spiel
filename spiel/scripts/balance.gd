class_name Balance
extends RefCounted
## Alle Preise, Mengen und Zeiten des Spiels stehen nur in dieser Datei.

# ---- Die Erde ----
const N := 80                        # Felder je Kante; 6 * 80 * 80 = 38.400 Felder
const RADIUS := 84.0                 # Meter
const LAYERS := 7                    # Schichten je Feld (für die Prozentzahl)
const SOIL_DEPTH := 1.0              # Meter Erde
const TOP_DEPTH := 2.0               # Meter Erde und Lehm zusammen = erste Schicht
const UNITS_PER_M := 20.0            # Mengeneinheiten je Meter und Feld
const EARTH_KILOTONS := 5972000000000000000   # Tonnen / 1000
const ZONE := 20                     # Gebiet = 20 x 20 Felder, zusammen 96 Gebiete
const ZONE_DONE := 0.98              # ab hier saugt die Station den Rest ein

# ---- Preise beim Hehler je Einheit ----
const PRICE := {"e": 1.0, "l": 2.0, "z": 7.0}

# ---- Werkzeuge ----
const TOOLS := {
	"spoon": {"units": 1.0, "time": 0.40, "depth": 1.0},
	"spade": {"units": 4.0, "time": 0.62, "depth": 2.0},
}
const BRUSH_CENTER := 0.6            # Anteil des Stichs im Feld selbst, der Rest geht an die Nachbarn
const REACH := 4.2

# ---- Tragen ----
const CAPACITY := {"pockets": 10.0, "bag": 25.0, "barrow": 100.0}
const CAPSULE := 40.0                # Platz in der Kapsel, solange man selbst startet
const FLIGHT_TIME := 5.0
const HQ_RADIUS := 4.8               # Meter, hier wird nicht gegraben

# ---- Laden ----
const SHOP := [
	{"id": "bag", "price": 25.0, "after": ""},
	{"id": "spade", "price": 90.0, "after": "bag"},
	{"id": "barrow", "price": 220.0, "after": "spade"},
	{"id": "press", "price": 400.0, "after": "barrow"},
	{"id": "cracker", "price": 300.0, "after": "press"},
	{"id": "refill", "price": 30.0, "after": "cracker", "repeat": true},
	{"id": "boots", "price": 420.0, "after": "cracker"},
]
const CRACKERS_START := 5
const CRACKERS_REFILL := 5
const CRACKER_RADIUS := 3.0          # Meter
const CRACKER_DEPTH := 0.9
const CRACKER_FUSE := 1.6

# ---- Stationsteile, der Reihe nach ----
const PARTS := [
	{"id": "antenna", "need": {"e": 30.0}},
	{"id": "door", "need": {"e": 100.0, "l": 100.0}},
	{"id": "guest", "need": {"z": 60.0}},
	{"id": "balcony", "need": {"e": 200.0, "z": 120.0}},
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

# ---- Speichern ----
const AUTOSAVE := 120.0

# ---- Grenzen für die festen Regeln 1 bis 3 (prüft tools/sim.gd) ----
const RULE_MAX_WAIT := 180.0
const RULE_NEW_FIRST_HOUR := 600.0
const RULE_HAND_SHARE := 0.25
