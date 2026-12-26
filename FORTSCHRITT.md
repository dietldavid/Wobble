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

3c. **Der Hafen in der Schüssel** – spielbar, wartet auf das Urteil. Ein Ort statt eines Korridors, Szene `raum_hafen`:
   Dorf, das auf das Kippen reagiert, fünf Aufgaben in freier Reihenfolge (drei reichen), Abend zieht mit den Laternen auf,
   eigene Musik, Finale mit eingefrorenem Wal und Fest. Automatische Spieler schaffen alle Aufgaben und den ganzen Ablauf.

## Offen

3d. Hafen nach dem Urteil ausbauen (Wal von innen, Baron Blubber, mehr Verstecke), danach ersetzt er Level 2
4. übrige Level umbauen: Verwandlungen, Arenen, Zwischenbosse in Level 2, 4 und 6, goldene Gegner
5. Finale gegen Baronesse Baiser, Ausbau der Backstube, Meisterprüfungen, Kostüme, Verstecke
6. Feinschliff, Bericht

## Als Nächstes

Urteil zum Hafen abwarten (Atmosphäre, gibt es genug zu tun?), dann 3d.

## Bekannt

- Hafen: Der Fortschritt (Laternen) wird noch nicht gespeichert, beim Verlassen fängt er neu an. Das Tor zurück verlangt deshalb kurzes Stehenbleiben.
- Klügere Gegner, Schwierigkeit, Zuckerrausch und Zutaten wirken schon in den alten Leveln. Dort gibt es aber noch keinen Backtisch und keine Arenen.
- Automatische Spieler in der Arena (je 3 Kämpfe pro Lauf): Der sture verliert auf allen drei Graden, auch auf Gemütlich. Der reagierende gewinnt auf Gemütlich und Normal immer, auf Meisterbäcker meistens (mit Zuckerguss gestartet).
- Streichreihenfolge bei Zeitnot: Kostüme, Meisterprüfungen, einzelne Rezepte.
