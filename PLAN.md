# Plan: ein Steam-Spiel mit vielen absurden Riesenjobs

Stand: 23. Dezember 2026. Noch ist nichts gebaut.

**Deine Vorgaben:** ein Kauf für alle Spiele, ein Spiel mit vielen Jobs, Claude schreibt den Code, du testest, entscheidest und vermarktest. Budget nur das Nötigste (etwa 150 €: 100 $ Steam-Gebühr, Gewerbeanmeldung je nach Gemeinde, kleiner Puffer), 5 bis 10 Stunden pro Woche.

**Meine Annahmen:** Du lebst in Deutschland, bist volljährig und hast einen Windows-PC zum Testen. Falls etwas davon nicht stimmt, sag es mir vor Schritt 1.

## 1. Was ich von der Idee halte

Ein Versuch mit kleinem Einsatz lohnt sich, eine sichere Einnahmequelle ist es nicht. Einzelne Spiele dieser Art verkaufen sich hervorragend, die meisten fast gar nicht. Das eine Sammelspiel, das deiner Idee am nächsten kommt, ging unter. Ein Einzelfall beweist nichts, aber ich vermute: Ein echtes gemeinsames Spiel hat bessere Chancen als eine Sammlung.

Reviews sind Bewertungen von Käufern. Sie zeigen grob, wie gut sich ein Spiel verkauft.

| Spiel | Was es ist | Preis | Reviews (23.12.2026) |
| --- | --- | --- | --- |
| [BleepWare Incrementals](https://store.steampowered.com/app/4637560/) | 5 Spiele in einem mit kleiner Verbindung, seit Juli 2026, fast genau deine Idee | 5,19 € | 2 |
| [Moon Sweepers](https://store.steampowered.com/app/5335510/) | Den Mond putzen, seit Oktober 2026, online mit bis zu 16 Leuten | 8,99 € | 22.523 |
| [Leaf it Alone](https://store.steampowered.com/app/3981100/) | Laub harken, allein | 5,49 € | 9.869 |
| [Hammer these nails!](https://store.steampowered.com/app/5229450/) | 10.000 Nägel einschlagen | 3,99 € | 100 |
| [Melt Antarctica](https://store.steampowered.com/app/5112160/) | Die Antarktis schmelzen, vom Föhn bis zum Himmelslaser | offen | erscheint Anfang 2027 |

- **Dafür spricht:** Leute kaufen absurde Fleißarbeit, auch ohne Mehrspieler.
- **Dagegen spricht:** 2026 kamen laut [Steam Revenue Calculator](https://steam-revenue-calculator.com/tags/incremental) schon rund 2.900 Spiele dieser Art heraus, 2025 waren es rund 900.
- **Alle vier Themen gibt es schon so oder sehr ähnlich**, oder sie kommen bald. Neu ist nur die Mischung: eine Firma, die all diese Aufträge annimmt. Damit muss das Spiel werben, nicht mit einem einzelnen Job.

## 2. Das Spiel

**Du leitest eine winzige Firma, die lächerlich große Aufträge annimmt.** Du fängst mit der Hand an und endest mit Maschinen, die alles allein erledigen. Geld und Upgrades gelten für alle Jobs.

| Job | Anfang | Ende |
| --- | --- | --- |
| 1. Rasen | Nagelschere | Mähdrescher-Flotte |
| 2. Nägel | ein Hammer, ein Nagel | 1 Million Nägel |
| 3. Mond | Putzlappen (die Zahnbürste nutzt schon Moon Sweepers) | glänzender Mond |
| 4. Eisplanet | Feuerzeug | ein ganzer Planet taut auf |

- **Umfang zum Start:** 4 Jobs, zusammen 3 bis 5 Stunden, mit einem echten Ende.
- **Nicht dabei:** Mehrspieler, Handyversion, Werbeanzeigen im Spiel. Mehrspieler hilft beim Verkaufen, ist für ein erstes Spiel aber zu aufwendig und fehleranfällig. Werbeanzeigen als Geschäftsmodell [verbietet Steam](https://partner.steamgames.com/steamdirect).
- **Technik:** Godot, ein kostenloses Programm zum Spielebauen ohne Abgaben, für Windows.
- **Preis:** 5,99 €. Das liegt zwischen den Vergleichsspielen.

## 3. Wie viel Geld du machen wirst

**Meine Schätzung: rund 1.000 € im ersten Jahr, vor Steuern.** Wahrscheinlich ist alles zwischen fast nichts und 2.000 €. Das ist eine Schätzung, keine Zusage.

Das mittlere Spiel dieser Art bringt nur rund 235 €. Ich setze also gut das Vierfache an. Das gilt nur, wenn Demo und Vormerkungen klappen.

### So verteilen sich die Einnahmen im Genre

Grundlage sind [5.814 Spiele](https://steam-revenue-calculator.com/tags/incremental) dieser Art auf Steam. Die Umsätze sind aus Reviews geschätzt, nicht offiziell. Für die Auszahlung rechne ich mit etwa 0,45 € je Dollar Umsatz, nach Steam-Anteil (30 %), Mehrwertsteuer, Rückgaben und Rabatten. Der Faktor ist meine Annahme.

| Umsatz gesamt | Anteil der Spiele | Bei dir kommen etwa an |
| --- | --- | --- |
| unter 1.000 $ | 60 % | 0 bis 450 € |
| 1.000 bis 10.000 $ | 26 % | 450 bis 4.500 € |
| 10.000 bis 100.000 $ | 10 % | 4.500 bis 45.000 € |
| über 100.000 $ | 4 % | über 45.000 € |

### Wie ich auf 1.000 € komme

1. **Vergleich über den Preis:** Spiele für 5 bis 10 $ machen im Mittel 2.200 $ Umsatz, das sind rund 1.000 € für dich.
2. **Gegenrechnung über Vormerkungen (Wishlists):**
   - Ich nehme 500 bis 1.500 Vormerkungen zum Start an. 500 wären schon ein Erfolg: Kleine Spiele gewannen beim Demo-Event im Februar 2026 [typischerweise rund 320 dazu](https://nextwishlist.com/guides/steam-next-fest-dates).
   - Die Verkäufe im ersten Monat setze ich bei 23 % davon an, also 115 bis 345. Der Wert stammt aus einer [Auswertung von 2024](https://gamalytic.com/blog/exploring-steam-wishlist-sale-ratio) mit größeren Spielen ab 5.000 Vormerkungen. Für kleine Spiele ist er unsicher.
   - Bei höchstens 3 € pro Verkauf sind das 350 bis 1.000 €. Nehme ich für das restliche Jahr noch einmal so viel an, werden es **700 bis 2.000 €**.

Ich nenne 1.000 € und nicht die Mitte der zweiten Rechnung, weil es dein erstes Spiel ist und kein Geld für ein Profi-Titelbild da ist.

### Was das für dich heißt

- **Kosten drin:** ab etwa 50 verkauften Spielen. Überschlagen aus der Verteilung schaffen das rund 4 von 10 Spielen nicht.
- **Stundenlohn:** Nach Abzug der Kosten bleiben etwa 850 € für 200 bis 400 Stunden, also rund 2 bis 4 € pro Stunde vor Steuern.
- **Chance auf einen echten Hit** (über 100.000 $ Umsatz): etwa 1 zu 25.

### So holst du am meisten heraus

- **Demo und Vormerkungen vor allem anderen.** Sie kosten kein Geld.
- **Kurzvideos vom Kontrast:** ein Hammer am Anfang, eine Million Nägel am Ende.
- **Nach dem Start:** neue Jobs als kostenlose Updates, Rabattaktionen und gemeinsame Pakete mit ähnlichen Spielen.
- **Weitere Sprachen** erst, wenn es sich verkauft.

## 4. Zeitplan mit Ausstiegspunkten

Du zahlst erst, wenn das Spiel fremden Leuten Spaß macht. Die Grenzwerte sind meine Vorschläge.

| Wann | Was passiert | Kosten |
| --- | --- | --- |
| Anfang Januar | Du wählst aus 4 Designs. Ich baue eine kurze Testversion mit Eisplanet und Nägeln, spielbar im Browser. | 0 € |
| Ende Januar | **Stopp 1:** 10 Fremde testen. Spielt mindestens die Hälfte freiwillig länger als 15 Minuten? Sonst ändern oder aufhören. Das Titelbild zeigt die Firma, der beliebtere Job steht im Vordergrund. | 0 € |
| Anfang Februar | Gewerbe anmelden, Steam-Konto anlegen, Gebühr zahlen. Die Prüfung dauert 15 bis 30 Tage. | etwa 150 € |
| Mitte März | Steam-Seite mit kurzem Werbevideo (Trailer) online. Ab jetzt 2 bis 3 Kurzvideos pro Woche. | 0 € |
| bis 25. April | **Stopp 2:** Anmeldung zum Demo-Event. Unter 300 Vormerkungen oder Demo wackelig? Dann im Oktober teilnehmen und frühestens im November veröffentlichen. | 0 € |
| bis 10. Mai | Demo mit den 2 besten Jobs bei Steam einreichen (allerletzter Termin: 24. Mai). | 0 € |
| 14. bis 21. Juni | Steam Next Fest, das große Demo-Event | 0 € |
| Ende Juni | **Stopp 3:** Unter 500 Vormerkungen: klein fertigstellen, nichts mehr investieren. 500 bis 2.000: wie geplant mit 4 Jobs veröffentlichen. Über 2.000: mehr Feinschliff und Sprachen. | 0 € |
| September | Veröffentlichung mit 4 Jobs | 0 € |
| danach | Neue Jobs als kostenlose Updates, Rabattaktionen, gemeinsame Pakete mit ähnlichen Spielen | 0 € |

- Jedes Spiel darf [nur einmal](https://partner.steamgames.com/doc/marketing/upcoming_events/nextfest) am Next Fest teilnehmen. Der Februar-Termin 2027 wurde [abgesagt](https://gamespace.com/all-articles/news/valve-cancels-february-2027-steam-next-fest/).
- In der Zeitfrage hatte ich 3 Jobs für die Demo genannt. 2 sind besser: weniger Arbeit, und es bleibt mehr zum Kaufen übrig.

### So kommt das Spiel auf Steam

1. Konto bei Steamworks (Steams Seite für Entwickler) anlegen, mit Ausweis, Bankkonto auf deinen Namen und Steuerangaben.
2. 100 $ Gebühr zahlen und die Prüfung abwarten.
3. Steam-Seite anlegen: Titelbild, Screenshots, Trailer, Beschreibung.
4. Fragebogen zum Inhalt ausfüllen. Daraus entsteht die Altersfreigabe.
5. Demo und Spiel hochladen, Preis festlegen.
6. Steam prüft Seite und Spiel, das dauert jeweils [1 bis 5 Tage](https://partner.steamgames.com/steamdirect).
7. Auf "Veröffentlichen" klicken.

Texte, Spieldateien und Anleitungen bereite ich vor. Konto, Ausweis, Bank und Zahlung musst du selbst erledigen.

### Dein größtes Risiko im Budget

Das Titelbild entscheidet, ob jemand auf dein Spiel klickt, und mit 150 € ist kein Profi drin. Wenn du irgendwo mehr ausgeben willst, dann hier, und erst nach Stopp 1.

## 5. Was du vielleicht nicht auf dem Schirm hast

| Was ist es? | Warum würde es dich erwischen? | Satz für deinen Auftrag |
| --- | --- | --- |
| **Wishlists** | Wer dich vormerkt, bekommt zum Start eine Nachricht. Ohne Vormerkungen fehlen dir die ersten Käufer. | "Die Steam-Seite geht online, lange bevor das Spiel fertig ist." |
| **Wartezeiten bei Steam** | Prüfung 15 bis 30 Tage, 21 Tage nach Zahlung, Seite mindestens 2 Wochen sichtbar. | "Plane alle Steam-Fristen rückwärts vom Termin." |
| **Die 100 $ Gebühr** | Du bekommst sie [erst ab 1.000 $ Umsatz](https://partner.steamgames.com/steamdirect) zurück. | "Gib vor dem ersten Test mit Fremden kein Geld aus." |
| **KI-Kennzeichnung** | Bilder, Töne und Texte aus KI musst du [auf Steam angeben](https://partner.steamgames.com/doc/gettingstarted/contentsurvey). Manche Käufer stört das. | "Nutze freie Grafik- und Tonpakete, führe eine Liste mit allen Lizenzen und gib KI-Inhalte auf Steam an." |
| **Altersfreigabe** | Ohne sie [zeigt Steam das Spiel in Deutschland nicht an](https://partner.steamgames.com/doc/gettingstarted/contentsurvey/germany). | "Fülle den Fragebogen zum Inhalt mit mir aus." |
| **Rückgabe** | Wer weniger als 2 Stunden gespielt hat, kann sein Geld innerhalb von 14 Tagen [zurückholen](https://store.steampowered.com/steam_refunds/). | "Das Spiel dauert mindestens 3 Stunden und wird nach 30 Minuten noch einmal deutlich besser." |
| **Langeweile** | Eine Million Klicks sind Arbeit. Spaß macht, dass man immer stärker wird. | "Alle paar Minuten gibt es ein Upgrade, das man sofort sieht und hört." |
| **Technik bei Riesenmengen** | Eine Million Grashalme bringen einen PC ins Stocken. | "Teste früh mit der vollen Menge auf einem schwachen PC." |
| **Gewerbe und Steuern** | Verkaufen mit Gewinnabsicht musst du anmelden. Bis [25.000 € Umsatz](https://www.finanzamt.nrw.de/steuerinfos/unternehmen/umsatzsteuer/kleinunternehmerinnen-und-kleinunternehmer) musst du dank der Kleinunternehmer-Regel normalerweise keine Umsatzsteuer abführen. Für die USA brauchst du ein Steuerformular (W-8BEN). | "Erinnere mich vor der Anmeldung bei Steam an Gewerbe, Finanzamt und Steuerformular." |
| **Kopieren** | Spielideen darf man nachmachen, Namen, Bilder und Texte nicht. | "Prüfe Namen und Titelbild auf Ähnlichkeit mit bestehenden Spielen." |

Die Punkte zu Gewerbe und Steuern ersetzen keine Beratung. Frag vor der Anmeldung kurz beim Finanzamt oder bei der IHK nach.

## 6. Dein verbesserter Auftrag

> Bau mit mir ein Steam-Spiel für Windows in Godot. Ich leite eine winzige Firma, die absurde Riesenaufträge annimmt: Rasen mähen, 1 Million Nägel einschlagen, den Mond putzen, einen Eisplaneten schmelzen. Geld und Upgrades gelten für alle Jobs. Die verrückte Firma ist das Aushängeschild, nicht ein einzelner Job. Kein Mehrspieler, keine Werbeanzeigen im Spiel. Preis 5,99 €. Ich habe 5 bis 10 Stunden pro Woche und keine Erfahrung, du schreibst den Code.
>
> Regeln:
> - Alle paar Minuten gibt es ein Upgrade, das man sofort sieht und hört. Nach 30 Minuten wird das Spiel noch einmal deutlich besser.
> - 4 Jobs, 3 bis 5 Stunden, mit einem echten Ende.
> - Teste früh mit der vollen Menge auf einem schwachen PC.
> - Nutze freie Grafik- und Tonpakete, führe eine Liste mit allen Lizenzen und gib KI-Inhalte auf Steam an.
> - Fülle den Fragebogen zum Inhalt mit mir aus.
> - Prüfe Namen und Titelbild auf Ähnlichkeit mit bestehenden Spielen.
> - Gib vor dem ersten Test mit Fremden kein Geld aus. Danach höchstens 150 €.
> - Plane alle Steam-Fristen rückwärts vom Termin. Die Steam-Seite geht online, lange bevor das Spiel fertig ist.
> - Erinnere mich vor der Anmeldung bei Steam an Gewerbe, Finanzamt und Steuerformular.
>
> Reihenfolge:
> 1. Zeig mir den Plan. **Stopp: Warte auf mein Okay.**
> 2. Zeig mir vier verschiedene Designs, ich wähle eins.
> 3. Bau eine Testversion mit Eisplanet und Nägeln für den Browser. **Stopp: 10 Fremde testen. Weiter nur, wenn mindestens 5 freiwillig länger als 15 Minuten spielen.**
> 4. Bau Steam-Seite, Trailer und Demo. **Stopp: Mindestens 300 Vormerkungen und eine stabile Demo bis 25. April? Sonst Next Fest im Oktober.**
> 5. Werte das Next Fest aus. **Stopp: Unter 500 Vormerkungen klein fertigstellen, 500 bis 2.000 wie geplant mit 4 Jobs, über 2.000 mehr Feinschliff.**
> 6. Bau die übrigen Jobs, teste alles und bereite die Veröffentlichung vor.
