# Wobble

3D-Plattformer in Godot 4.8: Klecks, ein kleiner Konditor-Roboter, surft auf Wellen, die er selbst in eine Welt aus Gelee stampft. Ein Zuckersturm hat die Festtagstorte zerlegt – hol die Teile und die Mini-Konditoren zurück.

Welt 1 „Der Geleegarten“: Wackelwiese, Puddingbecken, Sirupfälle und der Kampf gegen Baronesse Baiser.

## Starten

- **Spielen:** `build\Wobble.exe` doppelklicken.
- **Spielplatz:** `Spielplatz.bat` doppelklicken. Lobby mit acht Toren: sechs Verwandlungen, die Kampfarena und das neue Puddingbecken (im Bau). Eigener Spielstand, dein Fortschritt bleibt unberührt.
- **Im Editor:** Projektordner in Godot 4.8 öffnen und F5 drücken.
- **Direkt in eine Szene:** `build\Wobble.exe -- --scene=level2` (`title`, `hub`, `level1`, `level2`, `level3`, `boss`, `credits`, `test`, `spielplatz`, `raum_kugel`, `raum_glocke`, `raum_lasso`, `raum_wind`, `raum_lampe`, `raum_sahne`, `raum_arena`, `raum_puddingbecken`; frühere Entwürfe: `raum_becken`, `raum_kipp`, `raum_hafen`)

Der Spielstand wird automatisch gespeichert: `%APPDATA%\Godot\app_userdata\Wobble\spielstand.json`. Datei löschen = von vorn anfangen.

## Steuerung

| Aktion | Tastatur | Controller |
|---|---|---|
| Laufen | WASD oder Pfeiltasten | linker Stick |
| Springen, halten zum Schweben | Leertaste | A |
| Stampfen | Shift | X |
| Schneebesen-Wirbel | linke Maustaste oder E | B |
| Zuckerrausch bei voller Leiste | Q | Y |
| Verwandlung: Hauptaktion | linke Maustaste | B (Spritzbeutel: RT) |
| Spritzbeutel: zielen | rechte Maustaste | LT |
| Kamera | Maus | rechter Stick |
| Pause | Esc | Start |

**Wellensprung:** stampfen, der Welle nachlaufen, abspringen, sobald ihr Kamm golden leuchtet. Aus größerer Höhe gestampft wird die Welle stärker.

**Schwierigkeit:** Gemütlich, Normal (Voreinstellung) oder Meisterbäcker, im Pausemenü unter Optionen und in der Arena.

## Aufbau

- `scripts/core/tuning.gd` – **alle Spielwerte** (Tempo, Sprunghöhen, Wellen, Zeitfenster, Kamera)
- `scripts/core/waves.gd` und `shaders/wave.gdshaderinc` – dieselbe Wellenformel für Logik und Bild
- `scripts/core/` – außerdem Spielstand und Szenenwechsel (`game.gd`), Eingaben, Musik, Töne, Netze und Effekte (`kit.gd`)
- `scripts/core/balance.gd` – Schwierigkeitsgrade, Zuckerrausch, Zutaten und Rezepte
- `scripts/forms/` – die sechs Verwandlungen, je ein Baustein auf Grundlage von `form.gd`
- `scripts/play/` – Spielplatz: Lobby, Testräume, Arena
- `scripts/world/view_zone.gd` – Bereiche mit eigener Kameraansicht (Seite, von oben, Blick auf den Boss)
- `scripts/world/sea.gd` – kippbares Meer (flüssig oder fest), `tip_things.gd` – was mit ihm erstarrt; Werte in `tuning.gd` unter „Das Meer kippt“
- `scripts/becken/`, `shaders/becken/`, `models/becken/` – das Puddingbecken, Bauplan in `PLAN_PUDDINGBECKEN.md`
- `LEVELDESIGN.md` – Regeln für den Levelbau und der Entwurf je Level
- `scripts/player/`, `scripts/enemies/`, `scripts/world/` – Klecks, Gegner, Bausteine der Welt
- `scripts/levels/` – `level.gd` ist die Grundlage, darauf bauen Level 1 bis 3, Boss, Backstube, Vorgeschichte, Titelbild und Abspann auf
- `scripts/ui/` – Anzeige, Pausemenü, Optionen
- `models/`, `audio/` – vorberechnete Figuren und Musik, erzeugt von `tools/bake_models.gd` und `tools/bake_music.gd`

## Testen und bauen

`powershell -ExecutionPolicy Bypass -File tests\run.ps1` prüft alles (mehrere Minuten): Bewegung, Gegner, Speichern, Menüs, komplette Durchläufe aller Level, Bilder nach `shots/` und Bildraten. Einzelne Gruppen: `... run.ps1 level1 boss`. Spielplatz: `raum_kugel-fahrt`, `raum_arena-klug-1-0` (automatischer Spieler, Grad 1), `raum_kugel-tempo` (Bildrate); mit `-bild` am Ende entstehen Bilder aus der Bewegung. Die Bildraten am Netzteil messen; auf Akku kann der Grafiktreiber auf 30 FPS begrenzen.

Neu bauen: `godot --headless --path . --export-release "Windows" build/Wobble.exe` (braucht die offiziellen Export-Vorlagen für 4.8).
