--!strict
-- Alle Texte: erst Deutsch, dann Englisch
local X = { lang = "de" }
local D: { [string]: { string } } = {
	-- Materialien
	erde = { "Erde", "Soil" }, lehm = { "Lehm", "Clay" }, stein = { "Stein", "Stone" }, tief = { "Tiefengestein", "Deep rock" }, kohle = { "Kohle", "Coal" },
	kupfererz = { "Kupfererz", "Copper ore" }, eisenerz = { "Eisenerz", "Iron ore" }, golderz = { "Golderz", "Gold ore" }, diamant = { "Diamant", "Diamond" },
	sand = { "Sand", "Sand" }, kies = { "Kies", "Gravel" }, ziegel = { "Ziegel", "Bricks" }, beton = { "Beton", "Concrete" }, glas = { "Glas", "Glass" },
	kupfer = { "Kupferbarren", "Copper bar" }, eisen = { "Eisenbarren", "Iron bar" }, gold = { "Goldbarren", "Gold bar" }, stahl = { "Stahl", "Steel" },
	kupferblech = { "Kupferblech", "Copper sheet" }, eisenblech = { "Eisenblech", "Iron sheet" }, traeger = { "Stahlträger", "Steel beam" }, ring = { "Goldring", "Gold ring" }, krone = { "Krone", "Crown" },
	-- Anzeige
	left = { "Noch zu klauen", "Left to steal" }, earth_n = { "Erde Nr. %d", "Earth no. %d" }, carry = { "Ladung", "Load" }, kg = { "%s von %s kg", "%s of %s kg" },
	factory_min = { "Fabrik: %s $ pro Minute", "Factory: $%s per minute" }, power_n = { "Strom %d von %d", "Power %d of %d" }, power_low = { "Zu wenig Strom: Bau ein Windrad", "Not enough power: build a wind turbine" },
	controls = { "Steuerung", "Controls" }, goal = { "Dein Ziel", "Your goal" }, order = { "Bestellung, zahlt doppelt", "Order, pays double" }, team_n = { "%d Spieler graben mit", "%d players digging" },
	-- Steuerung rechts
	c_walk = { "Laufen", "Walk" }, c_dig = { "Graben (halten)", "Dig (hold)" }, c_use = { "Benutzen", "Use" }, c_jump = { "Springen", "Jump" }, c_fly = { "In der Luft halten: Jetpack", "Hold in the air: jetpack" },
	c_home = { "Zurück zur Zentrale", "Back to the hideout" }, c_shop = { "Laden", "Shop" }, c_tree = { "Skilltree", "Skill tree" }, c_up = { "Upgrades", "Upgrades" }, c_build = { "Fabrik bauen", "Build factory" },
	c_boom = { "Böller werfen: %d", "Throw firecracker: %d" }, c_leave = { "Aussteigen", "Get out" }, c_look = { "Station ansehen", "Look at the station" }, c_hide = { "Diese Liste ein/aus", "Show/hide this list" }, c_mouse = { "Linke Maustaste", "Left mouse" },
	c_space = { "Leertaste", "Space" }, c_place = { "Bauen, ziehen für Bänder", "Build, drag for belts" }, c_turn = { "Drehen", "Rotate" }, c_remove = { "Abreißen, Geld zurück", "Remove, full refund" }, c_mk = { "Maschine aufwerten", "Upgrade machine" },
	c_move = { "Kamera bewegen", "Move camera" }, c_zoom = { "Näher und weiter", "Zoom" }, c_wheel = { "Mausrad", "Wheel" }, c_done = { "Fertig gebaut", "Done building" }, c_right = { "Rechte Maustaste", "Right mouse" }, c_drive = { "Fahren", "Drive" },
	c_touch_dig = { "Finger auf die Erde halten", "Hold a finger on the soil" }, touch = { "Finger", "Finger" },
	-- Knoepfe
	b_dig = { "Graben", "Dig" }, b_home = { "Zentrale", "Hideout" }, b_menu = { "Laden", "Shop" }, b_build = { "Bauen", "Build" }, b_boom = { "Böller", "Boom" }, b_leave = { "Raus", "Exit" }, b_turn = { "Drehen (R)", "Rotate (R)" }, b_done = { "Fertig (B)", "Done (B)" },
	b_remove = { "Abreißen", "Remove" }, b_mk = { "Aufwerten", "Upgrade" },
	-- Fenster
	w_shop = { "Laden", "Shop" }, w_tree = { "Skilltree", "Skill tree" }, w_up = { "Upgrades", "Upgrades" }, w_station = { "Station", "Station" }, w_price = { "Preise", "Prices" }, w_set = { "Einstellungen", "Settings" },
	shop_sub = { "Alles beinahe ehrlich erworben", "Almost honestly acquired" }, tree_sub = { "Erst freischalten, dann kaufen oder bauen. Leuchtende Felder kannst du sofort nehmen.", "Unlock first, then buy or build. Glowing tiles are ready." },
	up_sub = { "Macht besser, was ihr schon habt. Gilt für das ganze Team.", "Improves what you already own. Counts for the whole team." }, station_sub = { "Bring Material zur violetten Luke oder schick es über eine Rampe. Rampen bauen zuerst ein, was fehlt.", "Bring material to the violet hatch or send it over a ramp. Ramps install missing parts first." },
	price_sub = { "Geld pro Kilo. Je weiter verarbeitet, desto mehr bringt es.", "Money per kilo. The more processed, the more it is worth." },
	open = { "Frei", "Unlocked" }, free = { "Gratis", "Free" }, buy = { "Kaufen", "Buy" }, owned = { "Gekauft", "Owned" }, level = { "Stufe %d von %d", "Level %d of %d" }, maxed = { "Voll", "Maxed" }, need_more = { "Es fehlen %s $", "$%s short" },
	shop_empty = { "Gerade nichts Neues. Schalte im Skilltree etwas frei.", "Nothing new right now. Unlock something in the skill tree." }, up_empty = { "Noch keine Upgrades. Schalte im Skilltree „Kraft und Tempo“ frei.", "No upgrades yet. Unlock “Power and speed” in the skill tree." },
	needs = { "Zuerst: %s", "First: %s" }, then_buy = { "Danach in den Läden an der Basis für %s $.", "Then $%s in the shops at the base." }, then_build = { "Danach mit B bauen, %s $ je Stück.", "Then build it with B, $%s each." }, then_up = { "Danach unter „Upgrades“.", "Then see “Upgrades”." }, then_now = { "Danach im Baumodus Maschinen mit V aufwerten.", "Then upgrade machines with V in build mode." },
	done = { "Fertig", "Done" }, part_now = { "Wird gebaut", "In progress" }, close = { "Schließen", "Close" }, unlock = { "Freischalten", "Unlock" },
	s_lang = { "Sprache: Deutsch", "Language: English" }, s_tune = { "Musik: %s", "Music: %s" }, s_music = { "Geräusche: %s", "Sounds: %s" }, on = { "an", "on" }, off = { "aus", "off" }, s_story = { "Geschichte noch einmal ansehen", "Watch the story again" }, s_new = { "Ganz von vorn anfangen", "Start all over" },
	s_world = { "Andere Welt laden: eigene oder die mit Freunden", "Load the other world: yours or the one with friends" }, welt_allein = { "Welt wechseln geht nur, wenn du allein auf dem Server bist.", "You can only switch worlds while you are alone on the server." },
	welt_keine = { "Du hast bisher nur diese eine Welt.", "So far you only have this one world." }, welt_da = { "Andere Welt geladen", "Other world loaded" }, welt_aus = { "Dafür muss das Speichern eingeschaltet sein.", "Saving has to be switched on for this." },
	s_sure = { "Wirklich? Euer Spielstand wird gelöscht.", "Really? Your save will be deleted." }, s_controls = { "Tastenliste rechts: %s", "Key list on the right: %s" },
	-- Dinge
	loeffel = { "Teelöffel", "Teaspoon" }, sack = { "Beutesack", "Loot sack" }, sack_d = { "Trägt 30 statt 12 Kilo Kapseln.", "Carries 30 instead of 12 kilos of capsules." }, spaten = { "Spaten", "Spade" }, spaten_d = { "Gräbt fünfmal so viel und kommt durch Lehm.", "Digs five times as much and gets through clay." },
	spitzhacke = { "Spitzhacke", "Pickaxe" }, spitzhacke_d = { "Baut Erze ab und schafft Stein.", "Mines ores and breaks stone." }, boeller = { "Böller", "Firecrackers" }, boeller_d = { "Reißen ein großes Loch. Werfen mit G.", "Blow a big hole. Throw with G." },
	nachschub = { "Fünf neue Böller", "Five more firecrackers" }, nachschub_d = { "Nachschub für die nächste Grube.", "Supplies for the next pit." }, hammer = { "Presslufthammer", "Jackhammer" }, hammer_d = { "Rattert schnell durch Stein und Erz.", "Rattles fast through stone and ore." },
	bohrer = { "Handbohrer", "Hand drill" }, bohrer_d = { "Bohrt sogar durch das harte Tiefengestein.", "Drills even through hard deep rock." }, karre = { "Schubkarre", "Wheelbarrow" }, karre_d = { "Trägt 110 Kilo und rollt neben dir her.", "Carries 110 kilos and rolls beside you." },
	stiefel = { "Sprungstiefel", "Spring boots" }, stiefel_d = { "Du springst so hoch wie ein Haus.", "Jump as high as a house." }, rakete = { "Jetpack", "Jetpack" }, rakete_d = { "Leertaste in der Luft halten: Du fliegst aus der Grube zurück nach oben.", "Hold jump in the air and fly out of the pit." },
	minibagger = { "Minibagger", "Mini digger" }, minibagger_d = { "Selbst fahren! Gräbt große Löcher und fasst 300 Kilo.", "Drive it yourself! Digs big holes, holds 300 kilos." },
	bagger = { "Großer Bagger", "Big digger" }, bagger_d = { "Selbst fahren! Schafft jede Schicht und fasst 1200 Kilo.", "Drive it yourself! Handles every layer, holds 1200 kilos." },
	schaufelrad = { "Schaufelradbagger", "Bucket-wheel digger" }, schaufelrad_d = { "Der Riese. Frisst sich durch alles und fasst 5000 Kilo.", "The giant. Eats through everything, holds 5000 kilos." },
	band = { "Förderband", "Conveyor belt" }, band_d = { "Dazu gehören Einwurf und Verladerampe.", "Comes with intake and loading ramp." }, einwurf = { "Einwurf", "Intake" }, einwurf_d = { "Hier kippst du deine Ladung hinein. Sie kommt in Kisten aufs Band.", "Tip your load in here. It goes onto the belt in crates." },
	rampe = { "Verladerampe", "Loading ramp" }, rampe_d = { "Ziel der Bänder: baut ein, was die Station braucht, und verkauft den Rest.", "Where belts end: installs what the station needs and sells the rest." },
	verteiler = { "Verteiler", "Splitter" }, verteiler_d = { "Verteilt Kisten reihum auf bis zu drei Bänder. Der Zusammenführer ist dabei.", "Spreads crates over up to three belts. Includes the merger." }, zusammen = { "Zusammenführer", "Merger" }, zusammen_d = { "Macht aus bis zu drei Bändern eins, schön der Reihe nach.", "Turns up to three belts into one, taking turns." },
	sortierer = { "Sortierer", "Sorter" }, sortierer_d = { "Ein Material fährt geradeaus, alles andere zur Seite. Mit E wählen.", "One material goes straight, the rest to the side. Choose with E." },
	presse = { "Ziegelpresse", "Brick press" }, presse_d = { "10 Lehm werden 5 Ziegel.", "10 clay become 5 bricks." }, trenner = { "Erzscanner", "Ore scanner" }, trenner_d = { "Scannt Erde, Stein und Tiefengestein und trennt sie in Sand, Lehm, Kohle und Erze.", "Scans soil, stone and deep rock and splits them into sand, clay, coal and ores." },
	brecher = { "Brecher", "Crusher" }, brecher_d = { "Stein wird Kies.", "Stone becomes gravel." }, mischer = { "Betonmischer", "Concrete mixer" }, mischer_d = { "Sand und Kies werden Beton.", "Sand and gravel become concrete." },
	ofen = { "Schmelzofen", "Furnace" }, ofen_d = { "Erze werden Barren, Sand wird Glas, Eisenerz mit Kohle wird Stahl.", "Ores become bars, sand becomes glass, iron ore with coal becomes steel." }, walzwerk = { "Walzwerk", "Rolling mill" }, walzwerk_d = { "Barren werden Bleche, Stahl wird zu Trägern.", "Bars become sheets, steel becomes beams." },
	schmiede = { "Goldschmiede", "Goldsmith" }, schmiede_d = { "Gold wird zu Ringen, mit Diamanten zu Kronen.", "Gold becomes rings, with diamonds it becomes crowns." }, mk2 = { "Maschinen Stufe 2", "Machines level 2" }, mk2_d = { "Jede Maschine kann 2,5-mal so schnell werden.", "Every machine can become 2.5 times as fast." },
	mk3 = { "Maschinen Stufe 3", "Machines level 3" }, mk3_d = { "Jede Maschine kann 6-mal so schnell werden.", "Every machine can become 6 times as fast." },
	roboter1 = { "Grabroboter", "Digger robot" }, roboter1_d = { "Fährt von allein zur Grube und bringt Erde und Lehm aufs Band.", "Goes to the pit on its own and brings soil and clay to the belt." }, roboter2 = { "Erzroboter", "Ore robot" }, roboter2_d = { "Sucht Erzadern, sogar unter der Erde.", "Finds ore veins, even underground." },
	roboter3 = { "Riesenroboter", "Giant robot" }, roboter3_d = { "Schafft jede Schicht und trägt 400 Kilo auf einmal.", "Handles every layer and carries 400 kilos at once." }, windrad = { "Windrad", "Wind turbine" }, windrad_d = { "Strom für weitere Maschinen und Roboter.", "Power for more machines and robots." },
	u_graben = { "Kraft und Tempo", "Power and speed" }, u_graben_d = { "Upgrades für alle Werkzeuge und Bagger.", "Upgrades for all tools and diggers." }, u_tragen = { "Platz und Beine", "Room and legs" }, u_tragen_d = { "Upgrades fürs Tragen und Laufen.", "Upgrades for carrying and walking." },
	u_handel = { "Handel", "Trade" }, u_handel_d = { "Upgrades für bessere Preise.", "Upgrades for better prices." }, u_fabrik = { "Fabrik-Tuning", "Factory tuning" }, u_fabrik_d = { "Upgrades für Bänder, Maschinen und Roboter.", "Upgrades for belts, machines and robots." },
	kraft = { "Kraft", "Power" }, kraft_d = { "Mehr Kilo pro Stich", "More kilos per strike" }, tempo = { "Tempo", "Speed" }, tempo_d = { "Weniger Zeit pro Stich", "Less time per strike" }, breite = { "Breite", "Width" }, breite_d = { "Breitere Löcher", "Wider holes" },
	arm = { "Reichweite", "Reach" }, arm_d = { "Weiter weg graben", "Dig from further away" },
	platz = { "Platz", "Room" }, platz_d = { "Mehr in Sack, Karre und Bagger", "More in sack, barrow and diggers" }, beine = { "Beine", "Legs" }, beine_d = { "Schneller laufen und fahren", "Walk and drive faster" }, preis = { "Hehler-Freunde", "Fence friends" }, preis_d = { "Mehr Geld für alles, was ihr verkauft", "More money for everything you sell" },
	rabatt = { "Mengenrabatt", "Bulk discount" }, rabatt_d = { "Alles wird billiger", "Everything gets cheaper" }, bandtempo = { "Bandtempo", "Belt speed" }, bandtempo_d = { "Alle Bänder laufen schneller", "All belts run faster" }, maschinen = { "Maschinentempo", "Machine speed" }, maschinen_d = { "Alle Maschinen arbeiten schneller", "All machines work faster" },
	roboter = { "Roboterkraft", "Robot power" }, roboter_d = { "Roboter graben und fahren schneller", "Robots dig and drive faster" },
	row0 = { "Graben", "Digging" }, row1 = { "Tragen und fahren", "Carry and drive" }, row2 = { "Maschinen", "Machines" }, row3 = { "Veredeln", "Refining" }, row4 = { "Roboter", "Robots" }, row5 = { "Verbessern", "Improve" },
	-- Station
	p_antenne = { "Antenne", "Antenna" }, p_antenne_d = { "Hehler funken Bestellungen. Sie zahlen doppelt.", "Fences radio you orders that pay double." }, p_boden = { "Tresorboden", "Vault floor" }, p_boden_d = { "Alles bringt 10 % mehr Geld.", "Everything sells for 10 % more." },
	p_dach = { "Tresordach", "Vault roof" }, p_dach_d = { "Platz für ein ganzes Haus: Klaut das Gartenhaus!", "Room for a whole house: steal the garden house!" }, p_tuer = { "Tresortür", "Vault door" }, p_tuer_d = { "Maschinen arbeiten 25 % schneller.", "Machines work 25 % faster." },
	p_huelle = { "Stahlhülle", "Steel hull" }, p_huelle_d = { "Roboter arbeiten 50 % schneller.", "Robots work 50 % faster." }, p_ring = { "Goldener Ring", "Golden ring" }, p_ring_d = { "Alles bringt 50 % mehr Geld.", "Everything sells for 50 % more." },
	-- Benutzen
	e_sell = { "Verkaufen", "Sell" }, e_build = { "In die Station einbauen", "Install in the station" }, e_shop = { "Laden öffnen", "Open shop" }, e_fill = { "Ladung einfüllen", "Tip in your load" }, e_sort = { "Material wählen", "Choose material" }, e_cars = { "Fahrzeuge herholen", "Bring the vehicles here" }, e_drive = { "Einsteigen", "Get in" }, e_hook = { "Haken befestigen", "Attach hook" }, e_crank = { "Kurbeln (halten)", "Crank (hold)" },
	sort_head = { "Was soll geradeaus fahren?", "What should go straight ahead?" }, now_n = { "Jetzt: %s", "Now: %s" },
	-- Ziele
	g_dig = { "Halte die linke Maustaste auf die Erde. Lauf dann über die Kapseln, um sie einzufegen.", "Hold the left mouse button on the soil. Then walk over the capsules to sweep them in." }, g_full = { "Bring deine Kapseln zur Verkaufsluke. Der Knopf „Zentrale“ (Q) bringt dich sofort hin.", "Take your capsules to the sales hatch. The “Hideout” button (Q) takes you there right away." }, g_tech = { "Skilltree (K): Schaltet „%s“ frei.", "Skill tree (K): unlock “%s”." }, g_buy = { "Läden an der Basis (L): Kauft „%s“.", "Shops at the base (L): buy “%s”." },
	g_save = { "Spart auf „%s“: %s von %s $", "Save up for “%s”: %s of $%s" }, g_belt = { "Drück B: Bau einen Einwurf, ein Band und am Ende eine Verladerampe.", "Press B: build an intake, a belt and a loading ramp at the end." }, g_house = { "Gartenhaus: Grabt rundherum tief, %d von %d Stellen.", "Garden house: dig deep all around it, %d of %d spots." }, g_hook = { "Gartenhaus: Befestigt die Haken, %d von 4.", "Garden house: attach the hooks, %d of 4." },
	g_crank = { "Gartenhaus: Kurbelt es hoch, %d von 5.", "Garden house: crank it up, %d of 5." }, g_part = { "Station, %s: noch %s", "Station, %s: still needs %s" }, g_next = { "Die Erde ist geklaut! Drück auf „Nächste Erde“.", "Earth is stolen! Press “Next Earth”." }, g_rest = { "Klaut den Rest der Erde.", "Steal the rest of the Earth." }, g_robot = { "Drück B: Bau einen Grabroboter ans Band.", "Press B: build a digger robot next to a belt." },
	next_earth = { "Nächste Erde klauen", "Steal the next Earth" }, win = { "Die Erde ist geklaut!", "The Earth is stolen!" }, win_d = { "Der goldene Pokal gehört euch. Aber da draußen gibt es noch eine Erde. Alles bringt dort %d %% mehr Geld, und ihr behaltet alles, was ihr habt.", "The golden trophy is yours. But there is another Earth out there. Everything sells for %d %% more there, and you keep all you have." },
	-- Meldungen
	voll = { "Voll! Bring die Kapseln weg, mit „Zentrale“ (Q) geht es schnell.", "Full! Take the capsules away, “Hideout” (Q) is the fast way." }, nicht_hier = { "Hier ist fester Boden. Grab auf der Seite, wo das Gartenhaus steht.", "Solid ground here. Dig on the garden house side." }, hier_wohnt = { "Hier wohnt noch Herr Krause.", "Mr. Krause still lives here." }, braucht_hacke = { "Eine Erzader! Dafür brauchst du die Spitzhacke.", "An ore vein! You need the pickaxe." }, braucht2 = { "Lehm. Dafür brauchst du den Spaten.", "Clay. You need the spade." },
	braucht3 = { "Stein. Dafür brauchst du die Spitzhacke.", "Stone. You need the pickaxe." }, braucht4 = { "Tiefengestein. Das schaffen nur Handbohrer und große Bagger.", "Deep rock. Only the hand drill and big diggers can do it." }, verkauft = { "+%s $", "+$%s" }, leer_tasche = { "Du hast gerade nichts dabei.", "You carry nothing right now." }, eingebaut = { "%s kg eingebaut", "%s kg installed" },
	langsam = { "Hartes Gestein: Damit geht es nur langsam. Schneller sind Handbohrer und große Bagger.", "Hard rock: this tool is slow here. The hand drill and big diggers are faster." },
	nichts_passt = { "Davon braucht die Station gerade nichts.", "The station needs none of that right now." }, eingefuellt = { "%s kg eingefüllt", "%s kg tipped in" }, einwurf_voll = { "Der Einwurf ist voll.", "The intake is full." }, bau_geld = { "Dafür fehlt euch Geld.", "Not enough money." }, bau_belegt = { "Hier steht schon etwas.", "Something is already here." }, bau_platz = { "Hier geht das nicht.", "Not here." }, bau_gesperrt = { "Erst im Skilltree freischalten.", "Unlock it in the skill tree first." },
	bau_roboter = { "Mehr als 40 Roboter gehen nicht.", "No more than 40 robots." }, abgerissen = { "Abgerissen: %s $ zurück", "Removed: $%s back" }, mk_fertig = { "Jetzt Stufe %d!", "Now level %d!" }, mk_geld = { "Fürs Aufwerten fehlt euch Geld.", "Not enough money to upgrade." }, mk_max = { "Das ist schon die beste Stufe.", "Already at the best level." }, mk_gesperrt = { "Die nächste Stufe erst im Skilltree freischalten.", "Unlock the next level in the skill tree first." }, mk_keine = { "Das kann man nicht aufwerten.", "This cannot be upgraded." },
	keine_boeller = { "Keine Böller mehr. Im Laden gibt es neue.", "Out of firecrackers. Buy more in the shop." }, nur_gastgeber = { "Das kann nur, wer zuerst da war.", "Only the first player here can do that." }, gespeichert = { "Gespeichert", "Saved" }, nicht_gespeichert = { "Speichern hat nicht geklappt. Ich versuche es gleich wieder.", "Saving failed. Trying again soon." },
	groesser = { "Verstärkung ist da: Die Erde ist jetzt größer!", "Reinforcements: the Earth is bigger now!" }, leer = { "Fast alles weg, den Rest saugt die Station ein!", "Almost empty, the station sucks up the rest!" }, bestellung_fertig = { "Bestellung geliefert, doppelt bezahlt!", "Order delivered, paid double!" }, bestellung_neu = { "Neue Bestellung: %s kg %s", "New order: %s kg %s" }, teil_fertig = { "Station: %s ist fertig!", "Station: %s is finished!" },
	tech_buy = { "%s freigeschaltet. Jetzt in den Läden an der Basis (L).", "%s unlocked. Now in the shops at the base (L)." }, tech_build = { "%s freigeschaltet. Bauen mit B.", "%s unlocked. Build with B." }, tech_up = { "%s freigeschaltet. Siehe Upgrades (U).", "%s unlocked. See upgrades (U)." }, tech_now = { "%s freigeschaltet. Im Baumodus mit V aufwerten.", "%s unlocked. Upgrade with V in build mode." }, gekauft = { "%s gekauft", "%s bought" }, up_fertig = { "%s ist jetzt Stufe %d", "%s is now level %d" },
	haus_weg = { "Das Gartenhaus fliegt zur Station! +%s $", "The garden house is off to the station! +$%s" }, boom = { "Rumms! +%s $", "Boom! +$%s" }, naechste = { "Willkommen auf Erde Nr. %d", "Welcome to Earth no. %d" }, baum = { "Pflanze eingepackt: +%s $", "Plant packed up: +$%s" },
	no_models = { "Die Blender-Modelle fehlen noch. In der Anleitung steht bei Schritt 2, wie du sie einfügst.", "The Blender models are missing. See step 2 of the guide." }, save_studio = { "Testmodus: Speichern ist noch aus. In der Anleitung steht, wie du es einschaltest.", "Test mode: saving is off. The guide explains how to turn it on." }, save_aus = { "Der Spielstand ließ sich nicht laden. Zur Sicherheit wird in dieser Runde nicht gespeichert.", "Your save could not be loaded. To be safe, this round will not be saved." }, save_kaputt = { "Der alte Spielstand ist nicht lesbar. Er bleibt erhalten, in dieser Runde wird nicht gespeichert.", "The old save cannot be read. It is kept; this round will not be saved." },
	-- ueber Maschinen
	st_stau = { "Stau: Dahinter geht es nicht weiter", "Jam: nothing moves on behind it" }, st_leer = { "Findet nichts mehr", "Finds nothing left" }, st_pfeil = { "Am Pfeil fehlt ein Band", "No belt at the arrow" },
	-- Herr Krause
	k1 = { "Guten Abend.", "Good evening." }, k2 = { "Was machen Sie da an meinem Garten?", "What are you doing to my garden?" }, k3 = { "Sind das Haken?", "Are those hooks?" }, k4 = { "Oh. Die Aussicht wird besser.", "Oh. The view is improving." }, k5 = { "Ich hole nur schnell meine Hausschuhe!", "Let me just get my slippers!" },
	-- Geschichte
	skip = { "Überspringen", "Skip" }, next = { "Weiter", "Next" }, start = { "Loslegen!", "Let's go!" },
	i1 = { "Heute Nacht ist die große Gala der Meisterdiebe. Jeder zeigt seine beste Beute.", "Tonight is the grand gala of the master thieves. Everyone shows off their best loot." }, i2 = { "Graf Langfinger hat ein ganzes Haus gestohlen. Baronin Schatten einen Schaufelradbagger.", "Count Lightfinger stole a whole house. Baroness Shadow stole a bucket-wheel digger." },
	i3 = { "Und Flink? Flinks größte Beute ist … ein Teelöffel.", "And Flink? Flink's biggest loot is … a teaspoon." }, i4 = { "Der ganze Saal lacht. Sogar der Kellner.", "The whole hall laughs. Even the waiter." }, i5 = { "„Lacht nur! Mit diesem Löffel klaue ich die ganze Erde!“", "“Go on, laugh! With this spoon I will steal the whole Earth!”" },
	i6 = { "„Schaffst du das, gehört dir der goldene Pokal“, sagt die Jury und kichert.", "“If you manage that, the golden trophy is yours,” says the jury and giggles." }, i7 = { "Noch in derselben Nacht baut Flink einen Tresor in den Himmel. Er ist riesig. Und leer.", "That very night Flink builds a vault in the sky. It is huge. And empty." }, i8 = { "Ein Loch. Ein Löffel. Eine Erde. Fang an!", "One hole. One spoon. One Earth. Get started!" },
	-- Lobby, Shop, Belohnungen
	mini_fahr = { "Mini-Rolli", "Mini roller" },
	mini_fahr_d = { "Fegt deine Kapseln auf und verkauft sie von allein.", "Sweeps up your capsules and sells them on its own." },
	mini_flug = { "Mini-Ufo", "Mini UFO" },
	mini_flug_d = { "Fliegt, trägt doppelt so viel und gräbt selbst ein wenig.", "Flies, carries twice as much and digs a little by itself." },
	besen = { "Breiter Besen", "Wide broom" },
	besen_d = { "Fegt Kapseln von weiter weg ein", "Sweeps in capsules from further away" },
	schub = { "Jetpack-Schub", "Jetpack thrust" },
	schub_d = { "Länger fliegen", "Fly for longer" },
	w_robux = { "Shop", "Shop" },
	w_bonus = { "Belohnungen", "Rewards" },
	w_dinge = { "Gegenstände", "Items" },
	w_maschinen = { "Maschinen", "Machines" },
	w_figur = { "Charakter-Upgrades", "Character upgrades" },
	w_roboter = { "Roboter und Maschinen", "Robots and machines" },
	robux_sub = { "Freiwillig, hilft dem ganzen Team. Zeiten mit Robux-Hilfe stehen in einer eigenen Rangliste.", "Optional, helps the whole team. Times with Robux help have their own leaderboard." },
	bonus_sub = { "Jeden Tag ein Geschenk, dazu Belohnungen für euren Fortschritt. Eine Pause schadet nicht, es geht weiter, wo du warst.", "A gift every day, plus rewards for your progress. Taking a break is fine, you continue where you left off." },
	dinge_sub = { "Alles beinahe ehrlich erworben", "Almost honestly acquired" },
	maschinen_sub = { "Kleine Helfer, Bagger zum Selberfahren und alles für die Fabrik", "Little helpers, diggers to drive and everything for the factory" },
	figur_sub = { "Macht dich und dein Team stärker, schneller und lässt euch mehr tragen.", "Makes you and your team stronger, faster and able to carry more." },
	locked = { "Erst im Skilltree", "Skill tree first" },
	factory_items = { "Für die Fabrik", "For the factory" },
	place_it = { "Bauen, %s $", "Build, $%s" },
	robux_buy = { "%s Robux", "%s Robux" },
	robux_test = { "Testen (gratis)", "Test (free)" },
	robux_owned = { "Gehört dir", "Yours" },
	robux_empty = { "Der Shop öffnet, sobald das Spiel fertig eingerichtet ist.", "The shop opens once the game is fully set up." },
	p_doppelt = { "Doppeltes Geld", "Double money" },
	p_doppelt_d = { "Für immer: Alles, was ihr verkauft, bringt doppelt so viel.", "Forever: everything you sell brings twice as much." },
	p_besen = { "Riesenbesen", "Giant broom" },
	p_besen_d = { "Für immer: Du fegst Kapseln aus doppelter Entfernung ein.", "Forever: you sweep in capsules from twice as far away." },
	p_vip = { "Meisterdieb", "Master thief" },
	p_vip_d = { "Für immer: Deine tägliche Belohnung zählt doppelt.", "Forever: your daily reward counts twice." },
	k_geld1 = { "Geldbündel", "Bundle of cash" },
	k_geld2 = { "Geldkoffer", "Briefcase of cash" },
	k_geld3 = { "Tresor voll Geld", "Vault full of cash" },
	k_geld_d = { "Gerade %s $. Je weiter ihr seid, desto mehr ist drin.", "$%s right now. The further you are, the more is inside." },
	k_geld_l = { "Je weiter ihr im Spiel seid, desto mehr ist drin.", "The further you are in the game, the more is inside." },
	k_boost = { "30 Minuten doppelt", "30 minutes double" },
	k_boost_d = { "Eine halbe Stunde lang bringt alles doppeltes Geld.", "Everything sells for double for half an hour." },
	k_boeller = { "20 Böller", "20 firecrackers" },
	k_boeller_d = { "Für viele große Löcher.", "For many big holes." },
	kauf_da = { "%s ist da! +%s $", "%s has arrived! +$%s" },
	tag_da = { "%s: +%s $", "%s: +$%s" },
	tag_n = { "Tägliche Belohnung", "Daily reward" },
	tag_geholt = { "Belohnung von Tag %d abgeholt", "Day %d reward collected" },
	tag_tag = { "Tag %d", "Day %d" },
	tag_hol = { "Abholen", "Collect" },
	tag_morgen = { "Morgen geht es weiter", "Come back tomorrow" },
	tag_head = { "Tägliche Belohnung", "Daily reward" },
	ziel_head = { "Belohnungen für euren Fortschritt", "Rewards for your progress" },
	post_wartet = { "Liegt bereit. Du bekommst es, sobald ein Spiel läuft.", "It is waiting for you and arrives as soon as a game is running." },
	g_boost = { "%d Min. doppeltes Geld", "%d min double money" },
	g_boom = { "%d Böller", "%d firecrackers" },
	g_pts = { "Geldpaket ×%d", "Cash pack ×%d" },
	z_fabrik = { "Erstes Geld mit der Fabrik", "First money from the factory" },
	z_1 = { "1 % der Erde geklaut", "1 % of the Earth stolen" },
	z_10 = { "10 % der Erde geklaut", "10 % of the Earth stolen" },
	z_25 = { "25 % der Erde geklaut", "25 % of the Earth stolen" },
	z_50 = { "Die halbe Erde geklaut", "Half the Earth stolen" },
	z_90 = { "90 % der Erde geklaut", "90 % of the Earth stolen" },
	z_100 = { "Die ganze Erde geklaut!", "The whole Earth stolen!" },
	ziel = { "Geschafft: %s! +%s $", "Achieved: %s! +$%s" },
	zeit_da = { "Eure Zeit: %s", "Your time: %s" },
	boost_n = { "Doppeltes Geld: %s", "Double money: %s" },
	leicht = { "Leicht", "Easy" },
	leicht_d = { "Weiche Erde, gute Preise. Zum Reinkommen.", "Soft soil, good prices. A gentle start." },
	mittel = { "Mittel", "Medium" },
	mittel_d = { "So ist das Spiel gedacht.", "The way the game is meant to be." },
	schwer = { "Schwer", "Hard" },
	schwer_d = { "Schwerere Erde, schlechtere Preise.", "Heavier soil, worse prices." },
	sehrschwer = { "Sehr schwer", "Very hard" },
	sehrschwer_d = { "3.000 $ Startgeld! Die Erde ist aber riesig schwer und dauert am längsten.", "$3,000 to start with! But the Earth is very heavy and takes the longest." },
	lobby_head = { "Treffpunkt der Diebe", "The thieves' hideout" },
	lobby_d = { "Stell dich mit deinem Team auf einen Startplatz.", "Step on a launch pad with your team." },
	platz_frei = { "Startplatz %d\nfrei", "Launch pad %d\nfree" },
	platz_n = { "%s\n%d von %d Spielern", "%s\n%d of %d players" },
	platz_los = { "Start in %d", "Starting in %d" },
	platz_voll = { "Dieser Startplatz ist voll. Nimm einen anderen.", "This launch pad is full. Take another one." },
	l_head = { "Neues Spiel", "New game" },
	l_diff = { "Wie schwer soll es sein?", "How hard should it be?" },
	l_size = { "Wie viele spielen mit?", "How many are playing?" },
	l_team = { "Dabei: %s", "Joining: %s" },
	l_go = { "Neue Erde klauen", "Steal a new Earth" },
	l_more = { "Weiterspielen: noch %s, %s", "Continue: %s left, %s" },
	l_sure = { "Sicher? Deine alte Erde wird ersetzt", "Sure? This replaces your old Earth" },
	l_wait = { "%s wählt gerade aus und startet dann.", "%s is choosing and will start soon." },
	l_leave = { "Zum Absteigen einfach vom Startplatz gehen.", "Just walk off the pad to leave." },
	start_los = { "Es geht los! Ihr fliegt zu eurer Erde.", "Here we go! You are flying to your Earth." },
	start_fehler = { "Das hat nicht geklappt. Versuch es gleich noch einmal.", "That did not work. Please try again in a moment." },
	rang_head = { "Schnellste Zeiten", "Fastest times" },
	rang_frei = { "Ohne Robux-Hilfe", "Without Robux help" },
	rang_plus = { "Mit Robux-Hilfe", "With Robux help" },
	rang_leer = { "Noch niemand. Sei die erste Person!", "Nobody yet. Be the first!" },
	s_lobby = { "Zurück in die Lobby (Spielstand wird gesichert)", "Back to the lobby (your progress is saved)" },
	e_daily = { "Belohnung abholen", "Collect reward" },
	e_robux = { "Shop öffnen", "Open shop" },
	b_shop = { "Shop", "Shop" },
	b_up = { "Upgrades", "Upgrades" },
	b_tree = { "Skilltree", "Skill tree" },
	b_bonus = { "Belohnung", "Rewards" },
	b_set = { "Menü", "Menu" },
	b_boom_n = { "Böller werfen: %d", "Throw firecracker: %d" },
	g_dig_t = { "Halte den Knopf „Graben“. Lauf dann über die Kapseln, um sie einzufegen.", "Hold the “Dig” button. Then walk over the capsules to sweep them in." },
	liegt = { "Hier liegen schon viele Kapseln. Lauf darüber und feg sie ein.", "There are many capsules here already. Walk over them to sweep them in." },
}
X.D = D
function X.num(v: number): string
	local units = { { 1e12, "Bio.", "T" }, { 1e9, "Mrd.", "B" }, { 1e6, "Mio.", "M" } }
	local de = X.lang == "de"
	for _, u in units do
		if v >= u[1] :: number then
			local s = string.format("%.2f", v / (u[1] :: number))
			return (if de then (string.gsub(s, "%.", ",")) .. " " else s) .. (if de then u[2] else u[3]) :: string
		end
	end
	local s = tostring(math.floor(v + 0.0001))
	local out = string.gsub(string.gsub(string.reverse(s), "(%d%d%d)", "%1" .. (if de then "." else ",")), "[%.,]$", "")
	return string.reverse(out)
end
function X.time(v: number): string
	local n = math.max(0, math.floor(v))
	return if n >= 3600 then string.format("%d:%02d:%02d", n // 3600, n // 60 % 60, n % 60) else string.format("%d:%02d", n // 60, n % 60)
end
function X.percent(v: number): string
	local s = string.format(if v > 0 and v < 0.1 then "%.2f" else "%.1f", v * 100)
	return if X.lang == "de" then (string.gsub(s, "%.", ",")) .. " %" else s .. " %"
end
function X.t(key: string, ...: any): string
	local e = D[key]
	if not e then
		return key
	end
	local s = e[if X.lang == "de" then 1 else 2] or e[1]
	if select("#", ...) == 0 then
		return s
	end
	local args = { ... }
	for i, a in args do
		if type(a) == "number" and string.find(s, "%%s") then
			args[i] = X.num(a)
		elseif type(a) == "string" and D[a] then
			args[i] = X.t(a)
		end
	end
	local ok, r = pcall(string.format, s, table.unpack(args))
	return if ok then r else s
end
return X
