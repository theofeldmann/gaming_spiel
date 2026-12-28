class_name T
extends RefCounted
## Alle Texte auf Deutsch und Englisch.

static var lang := "de"

const D := {
	"left": ["Noch zu klauen", "Left to steal"],
	"stolen": ["%s %% geklaut", "%s %% stolen"],
	"under": ["Unter 0,0001 % geklaut", "Less than 0.0001 % stolen"],
	"play": ["Loslegen", "Start"],
	"continue": ["Weiterspielen", "Continue"],
	"new_game": ["Neues Spiel", "New game"],
	"new_sure": ["Wirklich von vorn? Dein Spielstand wird gelöscht.", "Really start over? Your save will be deleted."],
	"yes_new": ["Ja, von vorn", "Yes, start over"],
	"cancel": ["Abbrechen", "Cancel"],
	"settings": ["Einstellungen", "Settings"],
	"quit": ["Beenden", "Quit"],
	"back": ["Zurück", "Back"],
	"pause": ["Pause", "Paused"],
	"resume": ["Weiter graben", "Keep digging"],
	"report": ["Testbericht kopieren", "Copy test report"],
	"report_ok": ["Kopiert. Du kannst ihn jetzt mit Strg+V einfügen.", "Copied. Paste it with Ctrl+V."],
	"title_sub": ["Testversion 1", "Test version 1"],
	"vol": ["Geräusche", "Sound effects"],
	"music": ["Musik", "Music"],
	"mouse": ["Maus-Tempo", "Mouse speed"],
	"fov": ["Sichtfeld", "Field of view"],
	"full": ["Vollbild", "Fullscreen"],
	"language": ["Sprache", "Language"],
	"on": ["An", "On"],
	"off": ["Aus", "Off"],
	"menu": ["Hauptmenü", "Main menu"],
	"k_pause": ["Pause und Einstellungen", "Pause and settings"],
	"k_walk": ["Laufen", "Walk"],
	"k_look": ["Umsehen", "Look around"],
	"mouse_key": ["Maus", "Mouse"],
	"s_hq": ["Zentrale", "Hideout"],
	"k_space": ["Erde ansehen", "View Earth"],
	"k_space_back": ["Zurück zum Graben", "Back to digging"],
	"k_hq": ["Zentrale holen", "Bring the hideout"],
	"k_cracker": ["Böller: %d", "Firecrackers: %d"],
	"mouse_right": ["Rechtsklick", "Right click"],
	"earth": ["Deine Erde", "Your Earth"],
	"vault": ["Dein Tresor", "Your vault"],
	"you": ["Hier gräbst du", "You dig here"],
	"spoon": ["Teelöffel", "Teaspoon"],
	"spade": ["Spaten", "Spade"],
	"e": ["Erde", "Soil"], "l": ["Lehm", "Clay"], "z": ["Ziegel", "Bricks"],
	"and": [" und ", " and "],
	# Beschriftungen an der Zentrale
	"s_sell": ["Verkaufen", "Sell"], "s_build": ["Einbauen", "Build"], "s_shop": ["Laden", "Shop"], "s_launch": ["Start", "Launch"], "s_press": ["Ziegelpresse", "Brick press"], "s_out": ["Ziegel", "Bricks"], "s_winch": ["Winde", "Winch"],
	# Hinweise mit E
	"p_sell": ["Beute verkaufen: +%d €", "Sell loot: +%d €"],
	"p_sell_none": ["Hier verkaufst du deine Beute. Du hast gerade nichts dabei.", "Sell your loot here. You carry nothing right now."],
	"p_capsule_full": ["Die Kapsel ist voll. Drück den roten Knopf.", "The capsule is full. Press the red button."],
	"p_build": ["In die Station einbauen: %s", "Build into the station: %s"],
	"p_build_none": ["Für „%s“ fehlt noch: %s", "“%s” still needs: %s"],
	"p_build_done": ["Alles eingebaut, was es in dieser Testversion gibt.", "Everything in this test version is built."],
	"p_shop": ["Laden öffnen", "Open shop"],
	"p_launch": ["Kapsel starten", "Launch capsule"],
	"p_launch_none": ["Die Kapsel ist leer.", "The capsule is empty."],
	"p_launch_auto": ["Startet jetzt von allein.", "Launches on its own now."],
	"p_fill": ["Lehm einfüllen: %d", "Pour in clay: %d"],
	"p_crank": ["Halten und kurbeln: noch %d Ziegel", "Hold to crank: %d bricks left"],
	"p_press_none": ["Hier wird aus 2 Lehm ein Ziegel.", "Turns 2 clay into a brick."],
	"p_take": ["%d Ziegel nehmen", "Take %d bricks"],
	"p_take_full": ["Kein Platz. Lade erst ab.", "No room. Unload first."],
	"p_take_none": ["Hier kommen die Ziegel heraus.", "Bricks come out here."],
	"p_hook": ["Haken befestigen", "Attach hook"],
	"p_winch": ["Halten und kurbeln", "Hold to crank"],
	"p_winch_none": ["Erst rundherum graben und alle Haken befestigen.", "Dig around it and attach all hooks first."],
	"p_tree": ["Baum einpacken: +%d €", "Pack up tree: +%d €"],
	"p_flower": ["Blume einstecken: +%d €", "Pocket flower: +%d €"],
	# Warum etwas nicht geht
	"f_full": ["Voll! Bring die Beute zur Zentrale.", "Full! Take the loot to the hideout."],
	"f_clay": ["Lehm. Dafür brauchst du den Spaten aus dem Laden.", "Clay. You need the spade from the shop."],
	"f_stone": ["Stein. Dafür gibt es im nächsten Kapitel den Presslufthammer.", "Stone. The jackhammer comes in the next chapter."],
	"f_water": ["Das Meer klaust du in einem späteren Kapitel.", "You steal the sea in a later chapter."],
	"f_blocked": ["Hier wohnt noch jemand.", "Somebody still lives here."],
	"f_hq": ["Hier steht deine Zentrale. Mit Q holst du sie woanders hin.", "Your hideout is here. Press Q to move it."],
	"f_hq_place": ["Hier ist kein Platz für die Zentrale.", "No room for the hideout here."],
	"f_no_cracker": ["Keine Böller mehr. Im Laden gibt es neue.", "Out of firecrackers. Buy more in the shop."],
	# Laden
	"shop": ["Laden", "Shop"],
	"shop_sub": ["Alles beinahe ehrlich erworben", "Almost honestly acquired"],
	"shop_need": ["Noch %d €", "%d € short"],
	"shop_next": ["Als Nächstes", "Coming next"],
	"i_bag": ["Beutesack", "Loot sack"], "i_bag_d": ["Trägt 25 statt 10.", "Carries 25 instead of 10."],
	"i_spade": ["Spaten", "Spade"], "i_spade_d": ["Gräbt viermal so viel und kommt durch Lehm.", "Digs four times as much and gets through clay."],
	"i_barrow": ["Schubkarre", "Wheelbarrow"], "i_barrow_d": ["Trägt 100 und rollt dir von allein hinterher.", "Carries 100 and rolls after you."],
	"i_press": ["Ziegelpresse", "Brick press"], "i_press_d": ["Macht aus 2 Lehm einen Ziegel. Der bringt 7 € statt 4 €.", "Turns 2 clay into a brick worth 7 € instead of 4 €."],
	"i_cracker": ["Böller", "Firecrackers"], "i_cracker_d": ["Fünf Stück. Reißen ein großes Loch. Wurf mit Rechtsklick.", "Five of them. Blow a big hole. Throw with right click."],
	"i_refill": ["Fünf neue Böller", "Five more firecrackers"], "i_refill_d": ["Nachschub für die nächste Grube.", "Supplies for the next pit."],
	"i_boots": ["Sprungstiefel", "Spring boots"], "i_boots_d": ["Du springst hoch wie ein Hausdach.", "Jump as high as a rooftop."],
	# Stationsteile
	"b_antenna": ["Antenne", "Antenna"], "b_antenna_d": ["Hehler funken dir jetzt Bestellungen. Sie zahlen doppelt.", "Fences now radio you orders. They pay double."],
	"b_door": ["Ladetür", "Loading door"], "b_door_d": ["Die Kapsel startet ab jetzt von allein.", "The capsule now launches on its own."],
	"b_guest": ["Gästezimmer", "Guest room"], "b_guest_d": ["Jetzt ist Platz für ein ganzes Haus. Hol dir das Gartenhaus!", "Room for a whole house now. Go get the garden house!"],
	"b_balcony": ["Balkon", "Balcony"], "b_balcony_d": ["Herr Krause gießt schon die Blumen.", "Mr. Krause is watering the flowers already."],
	"b_ready": ["%s fertig", "%s finished"],
	"unlocked": ["%s gekauft", "%s bought"],
	# Ziele
	"g_station": ["Station", "Station"], "g_shop": ["Laden", "Shop"], "g_order": ["Bestellung, zahlt doppelt", "Order, pays double"], "g_goal": ["Dein Ziel", "Your goal"],
	"g_dig": ["Halte die linke Maustaste gedrückt und grab los.", "Hold the left mouse button and dig."],
	"g_first_full": ["Deine Taschen sind voll. Geh zur Zentrale und drück bei „Verkaufen“ E.", "Your pockets are full. Go to the hideout and press E at “Sell”."],
	"g_first_fill": ["Grab weiter, bis deine Taschen voll sind.", "Keep digging until your pockets are full."],
	"g_save": ["%s: %d von %d €", "%s: %d of %d €"],
	"g_buy": ["%s: Du hast genug Geld. Geh zum Laden.", "%s: You have enough money. Go to the shop."],
	"g_part": ["%s: Bau noch %s ein.", "%s: Build in %s more."],
	"g_part_way": ["%s: Das Material ist unterwegs.", "%s: Material is on its way."],
	"g_part_launch": ["%s: Drück den roten Knopf, damit die Kapsel startet.", "%s: Press the red button to launch the capsule."],
	"g_house_dig": ["Gartenhaus: Grab rundherum tief, %d von %d Stellen.", "Garden house: dig deep all around it, %d of %d spots."],
	"g_house_hook": ["Gartenhaus: Befestige die Haken, %d von 4.", "Garden house: attach the hooks, %d of 4."],
	"g_house_lift": ["Gartenhaus: Kurble es an der Winde hoch.", "Garden house: crank it up at the winch."],
	"g_done": ["Grab so viel du willst. Der Stein kommt im nächsten Kapitel.", "Dig as much as you like. Stone comes next chapter."],
	"order_new": ["Neue Bestellung: %d %s, doppelt bezahlt", "New order: %d %s, pays double"],
	"order_done": ["Bestellung geliefert", "Order delivered"],
	"zone": ["Gebiet leer. Den Rest holt die Station.", "Area cleared. The station takes the rest."],
	"house_go": ["Das Gartenhaus fliegt zur Station!", "The garden house is off to the station!"],
	"saved": ["Gespeichert", "Saved"],
	"save_bad": ["Speichern hat nicht geklappt. Ist die Festplatte voll?", "Saving failed. Is the disk full?"],
	# Herr Krause
	"k_idle": ["Guten Abend.", "Good evening."],
	"k_dig": ["Was machen Sie da an meinem Garten?", "What are you doing to my garden?"],
	"k_hook": ["Sind das Haken?", "Are those hooks?"],
	"k_lift": ["Oh. Die Aussicht wird besser.", "Oh. The view is improving."],
	"k_go": ["Ich hole nur schnell meine Hausschuhe!", "Let me just get my slippers!"],
	# Schluss
	"end": ["Dein erstes Haus ist geklaut", "Your first house is stolen"],
	"end_text": ["Hier endet die Testversion. Im ganzen Spiel geht es weiter: Stein, Erze, Roboter, Förderbänder und am Ende der glühende Kern.", "This is the end of the test version. The full game goes on with stone, ores, robots, conveyor belts and finally the glowing core."],
	"end_time": ["Spielzeit", "Play time"], "end_dug": ["Abgetragen", "Dug up"], "end_money": ["Verdient", "Earned"],
	"tons": ["%s t", "%s t"],
	# Belastungstest
	"stress": ["Belastungstest läuft: noch %d Sekunden", "Stress test running: %d seconds left"],
	"stress_done": ["Belastungstest fertig: im Schnitt %d Bilder pro Sekunde, am langsamsten %d. Bitte merken.", "Stress test done: %d frames per second on average, %d at worst. Please note it down."],
}


static func t(key: String, args: Variant = null) -> String:
	if not D.has(key):
		return key
	var s: String = D[key][0 if lang == "de" else 1]
	return s if args == null else s % args


static func num(v: float, digits := 0) -> String:
	var s := String.num(v, digits) if digits > 0 else str(roundi(v))
	var parts := s.split(".")
	var whole := group(parts[0])
	if parts.size() == 1:
		return whole
	return whole + ("," if lang == "de" else ".") + parts[1]


static func group(s: String) -> String:
	var sep := "." if lang == "de" else ","
	var out := ""
	var n := s.length()
	for i in n:
		out += s[i]
		if (n - 1 - i) % 3 == 0 and i < n - 1 and s[i] != "-":
			out += sep
	return out


## "30 Erde und 20 Lehm"
static func amounts(d: Dictionary) -> String:
	var parts: PackedStringArray = []
	for m: String in ["e", "l", "z"]:
		if d.get(m, 0.0) >= 0.01:
			parts.append("%d %s" % [ceili(d[m] - 0.01), t(m)])
	return t("and").join(parts)
