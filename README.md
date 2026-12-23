# Wobble

3D-Plattformer in Godot 4.8: Klecks, ein kleiner Konditor-Roboter, surft auf Wellen, die er selbst in eine Welt aus Gelee stampft.

**Stand:** Schritt 1 von 6 – Spielgefühl auf der Testinsel. Optik, Level, Musik, Menüs und Speichern folgen.

## Starten

Projektordner in Godot 4.8 öffnen und F5 drücken, oder im Projektordner: `Godot_v4.8-stable_win64 --path .`

## Steuerung

| Aktion | Tastatur | Controller |
|---|---|---|
| Laufen | WASD | linker Stick |
| Springen, halten zum Schweben | Leertaste | A |
| Stampfen | Shift | X |
| Schneebesen-Wirbel | linke Maustaste (oder E) | B |
| Kamera | Maus | rechter Stick |
| Pause | Esc | Start |

**Wellensprung:** stampfen, der Welle nachlaufen, abspringen, sobald ihr Kamm golden leuchtet. Aus größerer Höhe gestampft wird die Welle stärker.

## Aufbau

- `scripts/core/tuning.gd` – **alle Spielwerte** (Tempo, Sprunghöhen, Wellen, Zeitfenster, Kamera)
- `scripts/core/waves.gd` und `shaders/wave.gdshaderinc` – dieselbe Wellenformel für Logik und Bild
- `scripts/core/` – außerdem Eingaben, Trefferpausen/Vibration, Töne, Mesh-Helfer
- `scripts/player/` – Bewegung, Animation, Landemarkierung, Kamera
- `scripts/world/` – Bausteine: Gelee-Insel, Keks, Marshmallow, Taler
- `scripts/levels/test_island.gd` – die Testinsel
- `tests/` – automatische Spieltests

## Testen

`powershell -ExecutionPolicy Bypass -File tests\run.ps1` spielt alle Gruppen parallel durch (rund 30 Sekunden) und legt Bilder in `shots/` ab. Einzelne Gruppen: `... run.ps1 route kamera`.
