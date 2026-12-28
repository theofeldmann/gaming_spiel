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
	"title_sub": ["Testversion 2", "Test version 2"],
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
	"hammer": ["Presslufthammer", "Jackhammer"], "digger": ["Minibagger", "Mini digger"],
	"e": ["Erde", "Soil"], "l": ["Lehm", "Clay"], "z": ["Ziegel", "Bricks"], "s": ["Stein", "Stone"], "k": ["Kies", "Gravel"], "b": ["Beton", "Concrete"],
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
	"f_clay": ["Lehm. Dafür brauchst du den Spaten: erst im Skilltree (K) freischalten, dann kaufen.", "Clay. You need the spade: unlock it in the skill tree (K), then buy it."],
	"f_stone": ["Stein. Dafür brauchst du den Presslufthammer aus dem Skilltree.", "Stone. You need the jackhammer from the skill tree."],
	"f_ore": ["Erz. Dafür kommt in Kapitel 3 der Bohrer.", "Ore. The drill comes in chapter 3."],
	"f_building": ["Hier steht etwas von dir. Mit B kannst du es abreißen.", "Something of yours is here. Press B to remove it."],
	"f_water": ["Das Meer klaust du in einem späteren Kapitel.", "You steal the sea in a later chapter."],
	"f_blocked": ["Hier wohnt noch jemand.", "Somebody still lives here."],
	"f_hq": ["Hier steht deine Zentrale. Mit Q holst du sie woanders hin.", "Your hideout is here. Press Q to move it."],
	"f_hq_place": ["Hier ist kein Platz für die Zentrale.", "No room for the hideout here."],
	"f_no_cracker": ["Keine Böller mehr. Im Laden gibt es neue.", "Out of firecrackers. Buy more in the shop."],
	# Laden, Upgrades und Skilltree
	"shop": ["Laden", "Shop"], "tab_buy": ["Kaufen", "Buy"], "tab_up": ["Upgrades", "Upgrades"], "tab_tree": ["Skilltree", "Skill tree"],
	"shop_sub": ["Alles beinahe ehrlich erworben", "Almost honestly acquired"],
	"up_sub": ["Macht besser, was du schon hast", "Improves what you already own"],
	"tree_sub": ["Erst freischalten, dann im Laden kaufen oder mit B bauen", "Unlock first, then buy in the shop or build with B"],
	"shop_need": ["Noch %d €", "%d € short"],
	"shop_empty": ["Gerade gibt es nichts Neues. Schalte im Skilltree etwas frei.", "Nothing new right now. Unlock something in the skill tree."],
	"shop_build": ["Förderbänder und Maschinen baust du draußen mit der Taste B.", "Build belts and machines outside with the B key."],
	"up_empty": ["Noch keine Upgrades. Schalte im Skilltree „Kraft und Tempo“ frei.", "No upgrades yet. Unlock “Power and speed” in the skill tree."],
	"up_max": ["Voll ausgebaut", "Maxed out"], "up_now": ["Jetzt %s", "Now %s"], "up_next": ["danach %s", "then %s"],
	"tree_open": ["Frei", "Unlocked"], "tree_locked": ["Gesperrt", "Locked"], "tree_later": ["Kapitel 3", "Chapter 3"],
	"tree_free": ["Gratis", "Free"],
	"tree_hint": ["Fahr mit der Maus über ein Feld, um mehr zu lesen. Leuchtende Felder kannst du sofort freischalten.", "Hover a tile to read more. Glowing tiles can be unlocked right away."],
	"tree_do_buy": ["Danach gibt es das im Laden für %d €.", "Then buy it in the shop for %d €."],
	"tree_do_build": ["Danach baust du es mit B, ein Stück kostet %d €.", "Then build it with B, %d € each."],
	"tree_do_up": ["Danach stehen die Stufen unter „Upgrades“.", "Then find the levels under “Upgrades”."],
	"tree_needs": ["Schalte zuerst frei: %s", "Unlock first: %s"],
	"row_0": ["Graben", "Digging"], "row_1": ["Tragen", "Carrying"], "row_2": ["Maschinen", "Machines"], "row_3": ["Automatik", "Automation"], "row_4": ["Verbessern", "Improving"],
	"i_bag": ["Beutesack", "Loot sack"], "i_bag_d": ["Trägt 25 statt 10.", "Carries 25 instead of 10."],
	"i_spade": ["Spaten", "Spade"], "i_spade_d": ["Gräbt viermal so viel und kommt durch Lehm.", "Digs four times as much and gets through clay."],
	"i_barrow": ["Schubkarre", "Wheelbarrow"], "i_barrow_d": ["Trägt 100 und rollt dir von allein hinterher.", "Carries 100 and rolls after you."],
	"i_press": ["Ziegelpresse", "Brick press"], "i_press_d": ["Macht aus 2 Lehm einen Ziegel. Der bringt 7 € statt 4 €.", "Turns 2 clay into a brick worth 7 € instead of 4 €."],
	"i_cracker": ["Böller", "Firecrackers"], "i_cracker_d": ["Fünf Stück. Reißen ein großes Loch. Wurf mit Rechtsklick.", "Five of them. Blow a big hole. Throw with right click."],
	"i_refill": ["Fünf neue Böller", "Five more firecrackers"], "i_refill_d": ["Nachschub für die nächste Grube.", "Supplies for the next pit."],
	"i_boots": ["Sprungstiefel", "Spring boots"], "i_boots_d": ["Du springst so hoch wie ein Hausdach.", "Jump as high as a rooftop."],
	"i_hammer": ["Presslufthammer", "Jackhammer"], "i_hammer_d": ["Rattert durch Stein, zwei Meter tiefer als der Spaten.", "Rattles through stone, two metres deeper than the spade."],
	"i_rocket": ["Raketenrucksack", "Rocket pack"], "i_rocket_d": ["Leertaste in der Luft gedrückt halten und fliegen.", "Hold space in mid-air to fly."],
	"i_digger": ["Minibagger", "Mini digger"], "i_digger_d": ["Mit F einsteigen. Gräbt riesige Löcher und fasst 300.", "Press F to get in. Digs huge holes and holds 300."],
	"i_drill": ["Bohrer", "Drill"], "i_drill_d": ["Kommt in Kapitel 3. Damit geht es an die Erze.", "Comes in chapter 3. It gets you to the ores."],
	"i_belt": ["Förderband", "Conveyor belt"], "i_belt_d": ["Dazu gehören Packstation und Verladerampe. Trägt Kisten von allein zur Station.", "Comes with packing station and loading ramp. Carries crates to the station."],
	"i_packer": ["Packstation", "Packing station"], "i_packer_d": ["Kipp deine Ladung hinein. Sie kommt in Kisten aufs Band.", "Tip your load in. It goes onto the belt in crates."],
	"i_ramp": ["Verladerampe", "Loading ramp"], "i_ramp_d": ["Ziel der Bänder: baut ein, was die Station braucht, und verkauft den Rest.", "Where belts end: builds what the station needs and sells the rest."],
	"i_autopress": ["Pressautomat", "Auto press"], "i_autopress_d": ["Macht aus 10 Lehm 5 Ziegel. Alles andere läuft einfach durch.", "Turns 10 clay into 5 bricks. Everything else just passes through."],
	"i_crusher": ["Brecher", "Crusher"], "i_crusher_d": ["Zermalmt 10 Stein zu 10 Kies. Alles andere läuft einfach durch.", "Crushes 10 stone into 10 gravel. Everything else just passes through."],
	"i_mixer": ["Betonmischer", "Concrete mixer"], "i_mixer_d": ["Mischt 5 Kies und 5 Lehm zu 5 Beton. Alles andere läuft einfach durch.", "Mixes 5 gravel and 5 clay into 5 concrete. Everything else just passes through."],
	"i_robot1": ["Grabroboter", "Digger robot"], "i_robot1_d": ["Gräbt die 8 Felder um seine Station leer und füllt das Band.", "Empties the 8 cells around its dock and fills the belt."],
	"i_robot2": ["Großer Grabroboter", "Big digger robot"], "i_robot2_d": ["Gräbt 24 Felder leer, auch Stein.", "Empties 24 cells, stone included."],
	"i_wind": ["Windrad", "Wind turbine"], "i_wind_d": ["Strom für fünf weitere Maschinen.", "Power for five more machines."],
	"i_splitter": ["Weiche", "Splitter"], "i_splitter_d": ["Verteilt Kisten reihum auf bis zu drei Bänder.", "Spreads crates over up to three belts."],
	"i_sorter": ["Sortierer", "Sorter"], "i_sorter_d": ["Ein Material fährt geradeaus, alles andere zur Seite. Mit E wählen.", "One material goes straight, the rest to the sides. Choose with E."],
	"i_u_dig": ["Kraft und Tempo", "Power and speed"], "i_u_dig_d": ["Upgrades für alle Werkzeuge: mehr pro Stich und schneller.", "Upgrades for all tools: more per strike, and faster."],
	"i_u_carry": ["Platz und Beine", "Room and legs"], "i_u_carry_d": ["Upgrades fürs Tragen und Laufen.", "Upgrades for carrying and walking."],
	"i_u_wide": ["Breite und Reichweite", "Width and reach"], "i_u_wide_d": ["Upgrades für breitere Löcher und längere Arme.", "Upgrades for wider holes and longer arms."],
	"i_u_trade": ["Handel", "Trade"], "i_u_trade_d": ["Upgrades für bessere Preise beim Verkaufen und Kaufen.", "Upgrades for better selling and buying prices."],
	"i_u_auto": ["Fabrik-Tuning", "Factory tuning"], "i_u_auto_d": ["Upgrades für Bänder, Maschinen und Roboter.", "Upgrades for belts, machines and robots."],
	"u_power": ["Kraft", "Power"], "u_power_d": ["Mehr Erde pro Stich", "More soil per strike"],
	"u_speed": ["Tempo", "Speed"], "u_speed_d": ["Weniger Zeit pro Stich", "Less time per strike"],
	"u_room": ["Platz", "Room"], "u_room_d": ["Mehr in Sack, Karre und Bagger", "More in sack, barrow and digger"],
	"u_legs": ["Beine", "Legs"], "u_legs_d": ["Schneller laufen und fahren", "Walk and drive faster"],
	"u_wide": ["Breite", "Width"], "u_wide_d": ["Breitere Löcher, noch mehr pro Stich", "Wider holes, even more per strike"],
	"u_reach": ["Reichweite", "Reach"], "u_reach_d": ["Weiter entfernt graben, in Metern", "Dig further away, in metres"],
	"u_price": ["Hehler-Freunde", "Fence friends"], "u_price_d": ["Mehr Geld für alles, was du verkaufst", "More money for everything you sell"],
	"u_cheap": ["Mengenrabatt", "Bulk discount"], "u_cheap_d": ["Alles, was du kaufst, wird billiger", "Everything you buy gets cheaper"],
	"u_beltspeed": ["Bandtempo", "Belt speed"], "u_beltspeed_d": ["Alle Bänder laufen schneller", "All belts run faster"],
	"u_machine": ["Maschinentempo", "Machine speed"], "u_machine_d": ["Presse, Brecher und Mischer sind schneller", "Press, crusher and mixer run faster"],
	"u_robot": ["Roboterkraft", "Robot power"], "u_robot_d": ["Grabroboter graben schneller", "Digger robots dig faster"],
	"tech_ok": ["%s freigeschaltet", "%s unlocked"],
	"tech_buy": ["Jetzt gibt es das im Laden.", "Now available in the shop."], "tech_build": ["Drück B, um es zu bauen.", "Press B to build it."], "tech_up": ["Die Stufen findest du unter „Upgrades“.", "Find the levels under “Upgrades”."],
	# Bauen
	"build_head": ["Bauen", "Build"], "k_build": ["Bauen", "Build"], "k_build_end": ["Fertig gebaut", "Done building"], "k_tree": ["Skilltree", "Skill tree"], "k_drive": ["Bagger fahren", "Drive digger"], "k_drive_end": ["Aussteigen", "Get out"],
	"k_place": ["Bauen, ziehen für Bänder", "Build, drag for belts"], "k_remove": ["Abreißen, Geld zurück", "Remove, full refund"], "k_turn": ["Drehen", "Rotate"], "k_pick": ["Auswählen", "Select"], "mouse_left": ["Linksklick", "Left click"], "mouse_wheel": ["Mausrad", "Mouse wheel"],
	"c_water": ["Im Meer kannst du nichts bauen.", "You cannot build in the sea."], "c_blocked": ["Hier wohnt noch jemand.", "Somebody still lives here."], "c_hq": ["Hier steht die Zentrale.", "The hideout is here."], "c_digger": ["Hier steht dein Bagger.", "Your digger is parked here."], "c_taken": ["Hier steht schon etwas.", "Something is already here."],
	"c_money": ["Dafür fehlt dir Geld.", "Not enough money."], "c_robots": ["Mehr als 60 Roboter gehen nicht.", "No more than 60 robots."], "c_locked": ["Erst im Skilltree freischalten.", "Unlock it in the skill tree first."],
	"p_pack": ["Ladung hineinkippen: %s", "Tip in your load: %s"], "p_pack_none": ["Packstation: Bring deine Ladung hierher. Vorrat: %d", "Packing station: bring your load here. Stock: %d"],
	"p_sorter": ["Geradeaus: %s. Drücken zum Wechseln", "Straight ahead: %s. Press to change"],
	"p_ramp": ["Verladerampe: %d € in der letzten Minute", "Loading ramp: %d € in the last minute"],
	"p_robot": ["%s: noch %d Einheiten in Reichweite", "%s: %d units left in range"],
	"p_machine": ["%s: %d %% Tempo", "%s: %d %% speed"],
	"p_power": ["Windrad: Strom %d von %d benutzt", "Wind turbine: %d of %d power used"],
	"p_drive": ["Einsteigen", "Get in"],
	"w_empty": ["Alles leer. Setz mich um!", "All dug out. Move me!"], "w_open": ["Am Pfeil fehlt ein Band. Drehen: B, dann R", "No belt at the arrow. To rotate: B, then R"], "w_stuck": ["Ausgang ist verstopft", "Output is blocked"], "w_wait": ["Wartet auf %s", "Waiting for %s"], "w_power": ["Zu wenig Strom", "Not enough power"],
	"robot_empty": ["Ein Grabroboter ist fertig. Bau ihn mit B woanders auf.", "A digger robot is done. Move it with B."],
	"power_info": ["Strom %d / %d", "Power %d / %d"], "income": ["Fabrik: %d € pro Minute", "Factory: %d € per minute"],
	"example": ["Fabrik ansehen (Beispiel)", "See a factory (example)"], "example_hi": ["Beispiel-Fabrik", "Example factory"], "example_hi_d": ["Hier ist alles schon freigeschaltet. Drück B und bau los. Dein Spielstand bleibt unberührt.", "Everything is unlocked here. Press B and build. Your save stays untouched."],
	"quality": ["Grafik", "Graphics"], "q_2": ["Hoch", "High"], "q_1": ["Mittel", "Medium"], "q_0": ["Niedrig", "Low"], "q_down": ["Die Grafik ist jetzt auf „%s“, damit es flüssig läuft.", "Graphics are now set to “%s” to keep things smooth."],
	# Stationsteile
	"b_antenna": ["Antenne", "Antenna"], "b_antenna_d": ["Hehler funken dir jetzt Bestellungen. Sie zahlen doppelt.", "Fences now radio you orders. They pay double."],
	"b_door": ["Ladetür", "Loading door"], "b_door_d": ["Die Kapsel startet ab jetzt von allein.", "The capsule now launches on its own."],
	"b_guest": ["Gästezimmer", "Guest room"], "b_guest_d": ["Jetzt ist Platz für ein ganzes Haus. Hol dir das Gartenhaus!", "Room for a whole house now. Go get the garden house!"],
	"b_balcony": ["Balkon", "Balcony"], "b_balcony_d": ["Herr Krause gießt schon die Blumen.", "Mr. Krause is watering the flowers already."],
	"b_store": ["Lagerhalle", "Warehouse"], "b_store_d": ["Mehr Platz zum Feilschen: Alles bringt 10 % mehr Geld.", "More room to haggle: everything sells for 10 % more."],
	"b_yard": ["Werft", "Shipyard"], "b_yard_d": ["Maschinen und Roboter arbeiten 25 % schneller.", "Machines and robots work 25 % faster."],
	"b_dome": ["Glaskuppel", "Glass dome"], "b_dome_d": ["Dein Tresor hat jetzt ein Dach aus Sternen.", "Your vault now has a roof of stars."],
	"b_ready": ["%s fertig", "%s finished"],
	"unlocked": ["%s gekauft", "%s bought"],
	# Ziele
	"g_station": ["Station", "Station"], "g_shop": ["Laden", "Shop"], "g_order": ["Bestellung, zahlt doppelt", "Order, pays double"], "g_goal": ["Dein Ziel", "Your goal"],
	"g_dig": ["Halte die linke Maustaste gedrückt und grab los.", "Hold the left mouse button and dig."],
	"g_first_full": ["Deine Taschen sind voll. Geh zur Zentrale und drück bei „Verkaufen“ E.", "Your pockets are full. Go to the hideout and press E at “Sell”."],
	"g_first_fill": ["Grab weiter, bis deine Taschen voll sind.", "Keep digging until your pockets are full."],
	"g_tree": ["Skilltree (Taste K): „%s“ freischalten", "Skill tree (K): unlock “%s”"], "g_tree_head": ["Neu", "New"],
	"g_belt": ["Drück B und bau eine Packstation, ein Band und am Ende eine Verladerampe.", "Press B and build a packing station, a belt and a loading ramp at the end."], "g_robot": ["Drück B und stell einen Grabroboter ans Band.", "Press B and place a digger robot next to a belt."],
	"g_save": ["%s: %d von %d €", "%s: %d of %d €"],
	"g_buy": ["%s: Du hast genug Geld. Geh zum Laden.", "%s: You have enough money. Go to the shop."],
	"g_part": ["%s: Bau noch %s ein.", "%s: Build in %s more."],
	"g_part_way": ["%s: Das Material ist unterwegs.", "%s: Material is on its way."],
	"g_part_launch": ["%s: Drück den roten Knopf, damit die Kapsel startet.", "%s: Press the red button to launch the capsule."],
	"g_house_dig": ["Gartenhaus: Grab rundherum tief, %d von %d Stellen.", "Garden house: dig deep all around it, %d of %d spots."],
	"g_house_hook": ["Gartenhaus: Befestige die Haken, %d von 4.", "Garden house: attach the hooks, %d of 4."],
	"g_house_lift": ["Gartenhaus: Kurble es an der Winde hoch.", "Garden house: crank it up at the winch."],
	"g_done": ["Bau deine Fabrik aus. Die Erze kommen in Kapitel 3.", "Grow your factory. The ores come in chapter 3."],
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
	"end_text": ["Kapitel 1 ist geschafft. Jetzt wird es größer: Im Skilltree warten Förderbänder, Roboter, Presslufthammer und Bagger. Damit baust du deine eigene Fabrik.", "Chapter 1 is done. Now it gets bigger: conveyor belts, robots, a jackhammer and a digger wait in the skill tree. Use them to build your own factory."],
	"end2": ["Die Glaskuppel leuchtet", "The glass dome is glowing"],
	"end2_text": ["Du hast alles aus Testversion 2 geschafft. Im ganzen Spiel geht es weiter: das Schloss, Erze, Bohrer, Öfen und am Ende der glühende Kern.", "You finished everything in test version 2. The full game goes on with the castle, ores, drills, furnaces and finally the glowing core."],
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
	for m: String in Balance.MATS:
		if d.get(m, 0.0) >= 0.01:
			parts.append("%d %s" % [ceili(d[m] - 0.01), t(m)])
	return t("and").join(parts)


## "Kies und Lehm"
static func names(d: Dictionary) -> String:
	var parts: PackedStringArray = []
	for m: String in Balance.MATS:
		if d.get(m, 0.0) > 0.01:
			parts.append(t(m))
	return t("and").join(parts)
