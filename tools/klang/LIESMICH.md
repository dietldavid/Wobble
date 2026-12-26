# Klangwerkstatt

Rechnet Musik und Töne des Puddingbeckens selbst (C#, keine Pakete, keine Aufnahmen) und legt sie als
komprimierte `.res` ab, die Godot ohne Fremdwerkzeug lädt.

    bash tools/werk.sh klang becken_boss          ein oder mehrere Stücke nach audio/becken/
    bash tools/werk.sh klang toene [name…]        Töne nach audio/klang/, ohne Namen alle
    bash tools/werk.sh klang liste                alle Namen
    bash tools/werk.sh klang stimmen              Stimmung der Instrumente prüfen

Ein Stück braucht 1 bis 20 s. Alles neu: in vier Aufrufen (`becken becken_strom` | `becken_konditorei becken_krawall
becken_bauch` | `becken_walritt becken_sprung becken_boss becken_strudel` | die Fanfaren). Jeder Aufruf hat seine
eigene Ablage. Bilder zum Nachsehen: `shots/klang_*.png`. Danach `tests/run.ps1 klang` laufen lassen.

## Stücke

| Stück | BPM | Länge | Spuren |
|---|---|---|---|
| becken | 118 | 81,4 s | oben, unten (gleiche Musik unter Wasser), lauf, gefahr, glanz |
| becken_strom | 156 | 61,5 s | oben, unten, jagd (ab Stufe 2) |
| becken_konditorei | 132, 3/4 | 65,5 s | grund, glas (in Bewegung), turm (ab Stufe 2) |
| becken_krawall | 138 | 55,7 s | stufe1, stufe2, stufe3 |
| becken_bauch | 72 | 66,7 s | grund (Herzschlag), perlen, gesang |
| becken_walritt | 108 | 70,7 s, einmal | melodie, begleitung, glanz; Notenliste in der JSON |
| becken_sprung | 126 | 30,5 s | anlauf (Stufe 1), gefroren (ab 2), klettern (ab 3, beginnt von vorn) |
| becken_boss | 148 | 51,9 s | stufe1, stufe2, stufe3 |
| becken_strudel | 172 | 50,2 s | eine |

Fanfaren für `Music.jingle(name)`: becken_rast 3,6 s, becken_fund 4,8 s, becken_raetsel 3,3 s, becken_staunen,
becken_sieg, becken_ziel.

Zu jedem Stück gehört `audio/becken/<stück>.json` mit bpm, beats, length, chords und notes ([Zeit, MIDI, Länge]).
Welche Spur wann klingt, steht in `PIECES` in `scripts/core/music.gd`.

## Im Spiel

    Music.play("becken_boss")   Music.stage(2)   Music.dive(true)   Music.duck(3.0)   Music.jingle("becken_fund")
    Music.song_time()   Music.beat()   Music.bpm   Music.notes("becken_walritt")   Music.sing(länge)   Music.tone(i)   Music.restart(sekunde)
    Sfx.play("kipp_fest")   Sfx.from("wal_1", ort)   Sfx.note("perle", Music.tone(i))   Sfx.bed("strudel", -20.0)
    Sfx.loop("fontaene", an, delta, 1.0, Sfx.faded(ort, -14.0))

`play()` ist für Klecks und Anzeigen (unter Wasser klar), `at()` und `from()` für die Welt (unter Wasser dumpf).

## Neues dazu

- **Ton:** in `toene/Toene.cs` eine Zeile in `Alle` und eine Funktion, die einen `Buf` liefert. Lautheit wird
  angeglichen; `Loud` schiebt sie. Gestimmte Töne auf C5 stimmen und in `Sfx.TUNED` eintragen.
- **Stück:** eine Funktion in `stuecke/`, Eintrag in `Lieder.Alle` (`Thema.cs`) und in `Music.PIECES`. Schreibweise der
  Noten siehe `noten/Noten.cs`, das gemeinsame Thema `stuecke/Thema.cs`. Die Ausgabe nennt unaufgelöste Vorhalte und
  Halbtonreibungen auf Schlägen.
- Godot spielt bei Schleifen die Stelle `loop_end` noch mit. Darum hängt `Qoa.Encode` den ersten Abtastwert hinten an.
