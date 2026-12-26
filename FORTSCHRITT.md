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

3b. **Das Meer kippt, Probe** – wartet auf das Urteil. Neue Leitidee fürs Puddingbecken (Plan in `PLAN_PUDDINGBECKEN.md`):
   flüssig oder fest, jederzeit. Szene `raum_kipp` mit vier Becken: durchbrechen, Fontänen, Fischzug, eigene Woge.

## Offen

3c. Alle zehn Abschnitte grob spielbar, dann Urteil, dann Grafik, Musik, Verstecke; danach ersetzt es Level 2
4. übrige Level umbauen: Verwandlungen, Arenen, Zwischenbosse in Level 2, 4 und 6, goldene Gegner
5. Finale gegen Baronesse Baiser, Ausbau der Backstube, Meisterprüfungen, Kostüme, Verstecke
6. Feinschliff, Bericht

## Als Nächstes

Urteil zum Kippen abwarten, Gefühl anpassen, dann 3c.

## Bekannt

- Klügere Gegner, Schwierigkeit, Zuckerrausch und Zutaten wirken schon in den alten Leveln. Dort gibt es aber noch keinen Backtisch und keine Arenen.
- Automatische Spieler in der Arena (je 3 Kämpfe pro Lauf): Der sture verliert auf allen drei Graden, auch auf Gemütlich. Der reagierende gewinnt auf Gemütlich und Normal immer, auf Meisterbäcker meistens (mit Zuckerguss gestartet).
- Streichreihenfolge bei Zeitnot: Kostüme, Meisterprüfungen, einzelne Rezepte.
