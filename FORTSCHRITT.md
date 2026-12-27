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
     2. Grafik stellenweise ungenau: Nacharbeit aller zehn Abschnitte läuft.
     3. Zu wenig Gegner: Gummibande an acht von zehn Abschnitten, neue Modelle. Fertig.
     4. Klecks fehlte Leben: tragender Rucksack, Düsenstoß, langer Kreisel, Eigenheiten, Stimme, Halstuch. Fertig.
     5. Boss unverständlich: Bildtafel je Phase, Tastenbild sofort, ruhiger erster Angriff. Fertig.
   - Danach entscheidet das Probespiel. Erst wenn es gefällt, ersetzt es Level 2.

## Offen

4. übrige Level umbauen: Verwandlungen, Arenen, Zwischenbosse in Level 2, 4 und 6, goldene Gegner
5. Finale gegen Baronesse Baiser, Ausbau der Backstube, Meisterprüfungen, Kostüme, Verstecke
6. Feinschliff, Bericht

## Bekannt

- Klügere Gegner, Schwierigkeit, Zuckerrausch und Zutaten wirken schon in den alten Leveln. Dort gibt es aber noch keinen Backtisch und keine Arenen.
- Automatische Spieler in der Arena (je 3 Kämpfe pro Lauf): Der sture verliert auf allen drei Graden, auch auf Gemütlich. Der reagierende gewinnt auf Gemütlich und Normal immer, auf Meisterbäcker meistens (mit Zuckerguss gestartet).
- Streichreihenfolge bei Zeitnot: Kostüme, Meisterprüfungen, einzelne Rezepte.
- Bildrate im Puddingbecken (1920×1080, Vollbild, ohne Bildratengrenze): 112 bis 151 FPS an den Messpunkten der Abschnitte 1 bis 7. Der Laptop drosselt die Grafikkarte zeitweise auf rund 29 statt 57 Watt. Dann senkt ein Sicherheitsnetz (`scripts/world/schaerfe.gd`) die innere Auflösung auf bis zu 50 % und hält so im Mittel rund 60 FPS, ohne es wären es 35. Die alten Level haben dieses Netz noch nicht.
- Im Bosskampf lag die Bildrate gedrosselt im Mittel bei 100 FPS, die langsamsten 2 % der Bilder bei 17,2 ms (Ziel 16,7), das längste bei 39 ms. Streng genommen ist das Ziel dort knapp verfehlt.
- Rein zufällig drückende Spieler (`b05-ahnungslos-<Startwert>-4`) schaffen den Flaschenturm in 110 s in vier von sieben Läufen. Die übrigen waren beim Ende der Zeit noch im Aufstieg.
- Behobene Sackgassen im Flaschenturm: zu wenig Platz zum Festmachen unter der Schokodecke, Niederlage im Augenblick des Abflugs, Niederlage kurz nach dem Abflug, „Zum Checkpoint“ mitten im Aufstieg. Tests: `b05-decke-*`, `b05-zurueck-*`.
- „Zum Checkpoint“ im Pausenmenü stellt den Abschnitt jetzt neu auf wie eine Niederlage. In geführten Fahrten (Walmaul, Walritt, Strudel) läuft die Fahrt weiter.
- Ob Klang und Musik gut klingen, hat noch niemand mit Ohren geprüft. Die Töne sind nur berechnet und technisch gemessen (`tools/werk.sh klang messe`).
