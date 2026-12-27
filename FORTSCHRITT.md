# Fortschritt zum Auftrag „abwechslungsreicher, tiefer, fordernder“

Der vollständige Auftrag steht in `AUFTRAG2.md`.

## Fertig

1. **Stand gesichert** (Commit vor dem Umbau).
2. **Spielplatz** – Urteil: Fähigkeiten sind cool, entscheidend ist jetzt das Leveldesign:
   - sechs Verwandlungen, jede als eigener Baustein in `scripts/forms/`, je ein Testraum mit Ofen, Aufgabe, Gegner und Ziel
   - Kampfarena „Krawallkuchen“ mit klügeren Gegnern, starken Varianten, Zuckerrausch, drei Rezepten und drei Schwierigkeitsgraden
   - Töne, Kamera und Bewegung je Verwandlung; Grafik bewusst einfach

3a. **Puddingbecken, Rohbau** – wartet auf das Urteil. Voller Ablauf mit neun Abschnitten, vier Kameraansichten und
   Zwischenboss, Grafik noch einfach. Entwurf und Regeln in `LEVELDESIGN.md`, Szene `raum_becken`. Das alte Level 2 ist unverändert.
   Erste Rückmeldung: in der Lagune nicht weitergewusst. Behoben: Blubberkuchen macht es vor, Taste steht am Glas,
   Hilfe und Goldfisch im ganzen Level, Test `raum_becken-ahnungslos-0` bis `-2`.

3b. **Das Meer kippt, Probe** – Urteil: Mechaniken gut, aber ein Showcase und kein Level. Neue Leitidee fürs Puddingbecken (Plan in `PLAN_PUDDINGBECKEN.md`):
   flüssig oder fest, jederzeit. Szene `raum_kipp` mit vier Becken: durchbrechen, Fontänen, Fischzug, eigene Woge.

3c. **Der Hafen** – verworfen. Urteil: falsche Richtung, gewünscht ist ein lineares, verspieltes Level wie bei Astro Bot, ohne Quests und Dorf.

## In Arbeit

3d. **Puddingbecken, das ganze Level** in Endqualität: Drehbuch in `PLAN_PUDDINGBECKEN.md`, Szene `raum_puddingbecken` (Spielplatz, Tor „Puddingbecken“).
   - Alle zehn Abschnitte sind gebaut und von Anfang bis Ende verbunden, dazu fünf Mini-Konditoren, goldene Krabbe, Kampfarena, Walritt, Boss und Strudel.
   - Grafik aus eigenen Modellen (`tools/baecker`), eigene Musik je Abschnitt, neue Töne und Klangkulissen (`tools/klang`), alte Töne unverändert.
   - Automatische Spieler laufen das Level in Teilen ohne Versetzen durch (`tests/run.ps1 pudding`).
   - Erstes Probespiel (27.12.2026): Aufbau gut. Kritik wird der Reihe nach abgearbeitet:
     1. Haus und Arena standen lose herum, das Haus war zu umgehen: Sie stecken jetzt in einer Tortenwand am Weg, Eingang mit Leuchtschrift. Fertig.
     2. Grafik stellenweise ungenau: alle zehn Abschnitte nachgearbeitet, Punktraster in den Schatten beseitigt, Bild bei gedrosselter Grafikkarte schärfer. Fertig.
     3. Zu wenig Gegner: Gummibande an acht von zehn Abschnitten, neue Modelle. Fertig.
     4. Klecks fehlte Leben: tragender Rucksack, Düsenstoß, langer Kreisel, Eigenheiten, Stimme, Halstuch. Fertig.
     5. Boss unverständlich: Bildtafel je Phase, Tastenbild sofort, ruhiger erster Angriff. Fertig.
   - Zweites Probespiel (27.12.2026): besser, aber das Gesamtbild wirkt nicht wie aus einem Studio. Daraufhin die Bildregie:
     - Kamera näher, tiefer und mit engerem Blickwinkel (`CAM_*` in `tuning.gd`), gilt für alle Level.
     - Tiefe Seitensonne, wenig kühles Schattenlicht, Dunst ab 45 m, ruhigerer und satterer Pudding, Kantenlicht an Klecks. Im Walbauch gibt es jetzt gerichtetes Licht mit Rippenschatten.
     - Anzeigen flach und ohne Ränder: Herzen, Taler, Mützen, dunkle Tafeln, ruhiger weißer Titel, Bossleiste, Bosstafel, Menüs, Titelbild.
     - Alte Level, Backstube, Titelbild und Endkampf haben Himmel und Licht des Puddingbeckens (`REGIE` in `world_look.gd`). Aufbau und Modelle dort sind unverändert.
   - Danach entscheidet das Probespiel. Erst wenn es gefällt, ersetzt es Level 2.

## Offen

4. übrige Level umbauen: Verwandlungen, Arenen, Zwischenbosse in Level 2, 4 und 6, goldene Gegner
5. Finale gegen Baronesse Baiser, Ausbau der Backstube, Meisterprüfungen, Kostüme, Verstecke
6. Feinschliff, Bericht

## Bekannt

- Klügere Gegner, Schwierigkeit, Zuckerrausch und Zutaten wirken schon in den alten Leveln. Dort gibt es aber noch keinen Backtisch und keine Arenen.
- Automatische Spieler in der Arena (je 3 Kämpfe pro Lauf): Der sture verliert auf allen drei Graden, auch auf Gemütlich. Der reagierende gewinnt auf Gemütlich und Normal immer, auf Meisterbäcker meistens (mit Zuckerguss gestartet).
- Streichreihenfolge bei Zeitnot: Kostüme, Meisterprüfungen, einzelne Rezepte.
- Der Laptop begrenzt die Grafikkarte zeitweise auf rund 29 statt 57 Watt. Volle Auflösung und volle Ausstattung schaffen dann im Puddingbecken nur 23 bis 28 FPS und in Level 1 27 FPS. Ein Sicherheitsnetz (`scripts\/world\/schaerfe.gd`, seit dem 27.12.2026 in allen Leveln) spart deshalb zuerst weiche Eckenschatten und teure Kantenglättung, erst danach innere Auflösung (bis 50 %).
- Mit neuer Bildregie, nicht gedrosselt: Kampfarena im Mittel 108 FPS, Fontänenriff 141, Stromschnelle 138, Walbauch 150, Level 1 117, Level 3 126, Endkampf 144, Backstube 152, die langsamsten 2 % zwischen 8 und 14 ms. Gedrosselt noch nicht neu gemessen.
- Gemessen am 27.12.2026, gedrosselt, mit Netz: Kampfarena im Mittel 66 FPS, Fontänenriff 70 FPS, Stromschnelle 80 FPS, Level 1 65 FPS, Level 3 62 FPS. Die Tests melden dort trotzdem einen Fehler, weil die langsamsten 2 % der Bilder 20 bis 27 ms brauchen (Ziel 16,7), an der Stromschnelle 19 ms. Ungedrosselt lagen die Messpunkte vorher zwischen 82 und 120 FPS.
- Offene Kleinigkeiten in der Grafik: ein einzelner schwarzer Bildpunkt im Lichtschein an Klecks unter Wasser (Ursache nicht gefunden).
- Gesamter Testlauf mit neuer Bildregie: 229 von 233 Gruppen in Ordnung. Rot sind drei Proben im verworfenen Hafen (`raum_hafen-finale`, `-ganz`, `-wild-2`) und der Zufallsspieler `b05-ahnungslos-2-4`.
- Gesamter Testlauf am 27.12.2026: 228 von 232 Gruppen in Ordnung. Danach behoben: Im Walbauch bekam keinen Tipp zum Magenbitter, wer ständig Perlen anschlug (`b07-ahnungslos-*-2`, jetzt 15 bis 33 s statt über 80 s). Offen: `b05-ahnungslos-2-4` (Zufallsspieler, siehe unten) und zwei Proben im verworfenen Hafen (`raum_hafen-finale`, `raum_hafen-wild-2`), nicht weiter verfolgt.
- Im Bosskampf lag die Bildrate gedrosselt im Mittel bei 100 FPS, die langsamsten 2 % der Bilder bei 17,2 ms (Ziel 16,7), das längste bei 39 ms. Streng genommen ist das Ziel dort knapp verfehlt.
- Rein zufällig drückende Spieler (`b05-ahnungslos-<Startwert>-4`) schaffen den Flaschenturm in 110 s in vier von sieben Läufen. Die übrigen waren beim Ende der Zeit noch im Aufstieg.
- Behobene Sackgassen im Flaschenturm: zu wenig Platz zum Festmachen unter der Schokodecke, Niederlage im Augenblick des Abflugs, Niederlage kurz nach dem Abflug, „Zum Checkpoint“ mitten im Aufstieg. Tests: `b05-decke-*`, `b05-zurueck-*`.
- „Zum Checkpoint“ im Pausenmenü stellt den Abschnitt jetzt neu auf wie eine Niederlage. In geführten Fahrten (Walmaul, Walritt, Strudel) läuft die Fahrt weiter.
- Ob Klang und Musik gut klingen, hat noch niemand mit Ohren geprüft. Die Töne sind nur berechnet und technisch gemessen (`tools/werk.sh klang messe`).
