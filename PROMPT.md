# Auftrag: „Wobble“ – Welt 1 als fertiges, poliertes Spiel

Baue in `C:\Users\david\wobble` mit Godot 4.8 und GDScript einen 3D-Plattformer im Geist von Astro Bot und Sackboy. Umfang: Welt 1 „Geleegarten“ mit drei Leveln und einem Mini-Boss, vom Titelbild bis zum Abspann durchspielbar.

Das Spiel soll vor allem Spaß machen. Wenn du zwischen mehr Inhalt und besserem Spielgefühl wählen musst, nimm das Spielgefühl. Lieber drei Level, in denen jeder Sprung sitzt, als sechs mittelmäßige.

Arbeite selbstständig bis zum Ende durch. Kleine Design-Entscheidungen triffst du selbst. Frag mich nur, wenn etwas den Umfang oder die Kernidee ändern würde.

## Ausgangslage

- Godot 4.8 ist über winget installiert. Programme: `C:\Users\david\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\`. Die Datei mit `_console.exe` gibt Ausgaben im Terminal aus.
- Rechner: RTX 3060 Laptop, Ryzen 9 5900HX, Windows 11.
- Im Ordner liegt ein Codeentwurf: Gelee-Insel, Spieler, Gegner, Taler, Kamera, synthetische Sounds, drei Shader und ein Autotest. Der Autotest ist nie bis zum Ende durchgelaufen, der Entwurf gilt also als ungeprüft. Lies ihn zuerst. Übernimm, was gut ist, und ersetze den Rest.
- Das Git-Repository ist angelegt, hat aber noch keinen Commit.

## Kernidee

**Du surfst auf Wellen, die du selbst in eine Welt aus Gelee stampfst.** Ein Stampfer schickt eine sichtbare, ringförmige Welle durch den Boden. Läufst du mit ihr mit und springst auf ihrem Kamm ab, fliegst du viel höher als normal. Jedes Level und jeder Gegner soll mit dieser Idee spielen.

**Technischer Grundsatz:** Die Welle ist eine Formel, die im Shader und in der Spiellogik identisch gerechnet wird. Was der Spieler sieht, ist genau das, worauf er steht. Keine Softbody-Simulation.

**Held:** Klecks, ein kleiner Konditor-Roboter mit LED-Augen im dunklen Visier, Kochmütze und Schneebesen. Er zeigt Gefühle über Augen und Körperhaltung: Er freut sich, erschrickt, wackelt an Kanten mit den Armen und spielt herum, wenn man ihn stehen lässt.

**Story:** Der Zuckersturm hat die große Festtagstorte zerlegt. Klecks holt ihre Teile zurück und rettet versteckte Mini-Konditoren. Erzähl das ohne lange Texte, über kurze Szenen und die Umgebung.

Figuren, Namen und Gestaltung sind eigenständig. Astro Bot und Sackboy sind Vorbilder für Qualität und Stimmung, übernimm daraus keine Figuren, Logos oder Level.

## Steuerung und Spielgefühl

| Aktion | Tastatur | Controller | Verhalten |
|---|---|---|---|
| Laufen | WASD | linker Stick | direkt, schnell auf Tempo, enge Kurven |
| Springen | Leertaste | A | Höhe hängt von der Haltedauer ab |
| Schweben | Leertaste halten | A halten | etwa eine Sekunde, mit sichtbaren Düsen |
| Stampfen | Shift | X | kurzes Ausholen, harter Sturz, Welle; mehr Fallhöhe ergibt eine stärkere Welle |
| Schneebesen-Wirbel | linke Maustaste | B | Nahkampf rundum, zieht Taler an |
| Kamera | Maus | rechter Stick | weich, zeigt den Weg, verschwindet nie in Objekten |
| Pause | Esc | Start | Weiter, Checkpoint, Optionen, Beenden |

- Die Steuerung verzeiht: Coyote-Time, Sprungpuffer und ein großzügiges Zeitfenster für den Wellensprung.
- Klecks muss seine eigene Welle bequem einholen können. Der Wellensprung soll nach wenigen Versuchen gelingen und sich jedes Mal großartig anfühlen.
- Ein Schatten oder Marker unter Klecks zeigt in der Luft immer, wo er landet.
- Jede Aktion bekommt eine Reaktion aus Animation, Ton, Partikeln und bei Controllern Vibration. Nutze Squash & Stretch, kurze Trefferpausen und dezentes Kamerawackeln.
- Fast alles in der Welt reagiert auf Berührung: Es wackelt, quietscht, biegt sich oder zerplatzt.

## Inhalt

Führe jede Idee nach demselben Muster ein: gefahrlos kennenlernen, anwenden, mit einem Dreh überraschen, im Finale kombinieren. Ein Level dauert beim ersten Durchlauf etwa 5 bis 8 Minuten.

1. **Wackelwiese:** Bewegung, Stampfen, erster Wellensprung. Alles wird durch den Levelaufbau gelernt, Texte zeigen nur kurz die Taste.
2. **Puddingbecken:** Neue Materialien. Gelee federt, Schokolade bremst, Karamell klebt, Keks zerbricht nach kurzer Zeit. Wellen laufen über schwimmende Inseln.
3. **Sirupfälle:** Höhenlevel mit Wellen in Folge, beweglichen Plattformen und einer schnellen Rutschpartie als Höhepunkt.
4. **Mini-Boss „Baronesse Baiser“** (Dienerin von Baron Baiser, der erst später im Spiel auftaucht): Sie schickt eigene Wellen. Man springt darüber, reitet auf ihnen und trifft sie dadurch von oben. Drei Phasen, klar lesbare Ankündigungen, höchstens 3 Minuten.

**Gegner:** mindestens vier Typen, die sich deutlich verschieden spielen. Mindestens einer lässt sich durch Wellen hochwerfen, mindestens einer erzeugt selbst nutzbare Wellen.

**Sammeln:** Taler überall als Wegweiser, dazu pro Level fünf versteckte Mini-Konditoren und ein Tortenteil am Ende. Gerettete Mini-Konditoren sind danach sichtbar in der Backstube unterwegs, die als kleine Oberwelt die Level verbindet.

**Schwierigkeit:** Der Hauptweg ist entspannt, die Extras sind knifflig. Drei Herzen, viele Checkpoints, nach einem Fehler in unter zwei Sekunden weiterspielen. Keine Game-over-Strafe.

## Grafik

Zielbild: eine hochwertige Miniaturwelt aus Süßigkeiten, sonnig, glänzend, zum Anfassen. Runde Formen, klare Silhouetten, kräftige Farben mit einer festen Palette pro Level. Klecks, Gegner und begehbare Flächen heben sich immer deutlich vom Hintergrund ab.

Shader, die sichtbar sein sollen:
- Gelee: durchscheinend, mit Luftblasen in der Tiefe, Glanzkante, Dellen unter den Füßen, Wellen
- Schokolade: fließend, mit Sahneschlieren und Reaktion auf Klecks
- Zuckerglitzer, der je nach Blickwinkel funkelt
- Karamell: zäh, golden, mit Licht von hinten
- Gras oder Streusel in großer Zahl, die sich vor Klecks und durch Wellen biegen
- Klecks: Klarlack und animierte LED-Augen

Dazu stimmiges Licht, weiche Schatten, Umgebungsverdeckung, dezentes Leuchten und Tiefenwirkung im Hintergrund.

Baue alle Modelle, Texturen und Effekte im Code oder als Godot-Ressourcen, ohne heruntergeladene Assets. Einfache Grundkörper reichen für Hauptfiguren nicht: Baue eigene Meshes mit runden Übergängen, damit nichts zusammengesteckt aussieht.

## Ton

Erzeuge Effekte und Musik ebenfalls selbst. Jedes Level hat eine fröhliche, eigene Melodie in mehreren Spuren, die je nach Situation dazukommen. Bei schnell gesammelten Talern steigt der Ton an. Musik und Effekte sind getrennt regelbar.

## Rahmen

Titelbild, Backstube als Oberwelt, Pausemenü, automatisches Speichern, Abspann. Optionen für Lautstärke, Grafikstufe, Vollbild, Kamera-Empfindlichkeit, invertierte Kamera und reduziertes Kamerawackeln. Alle Menüs funktionieren mit Controller und Tastatur. Alle Texte sind deutsch, mit Umlauten. Tastenhinweise passen sich dem benutzten Eingabegerät an.

## Vorgehen

Arbeite in dieser Reihenfolge und mach nach jedem Schritt einen lokalen Git-Commit. Nichts pushen.

1. **Spielgefühl:** Klecks, Kamera, Wellen und Wellensprung auf einer Testinsel. Geh erst weiter, wenn sich das nachweislich zuverlässig spielen lässt, denn alles andere baut darauf auf.
2. **Optik:** dieselbe Testinsel auf Endqualität bringen. Sie ist danach der Maßstab für alle Level.
3. **Level 1** vollständig, einschließlich Ton, Checkpoints und Geheimnissen.
4. **Level 2 und 3, Mini-Boss.**
5. **Backstube, Menüs, Speichern, Abspann.**
6. **Feinschliff:** alles noch einmal durchspielen und die schwächsten Stellen verbessern.

Halte den Code übersichtlich: Level bestehen aus wiederverwendbaren Bausteinen, Spielwerte stehen an einer Stelle und sind leicht zu ändern. Agents darfst du einsetzen, wenn sich unabhängige Teile parallel bauen lassen, zum Beispiel Musik und Menüs. Spielgefühl und Grafikstil bleiben in einer Hand.

## Prüfen

Du kannst das Spiel nicht selbst in der Hand halten, also miss und sieh nach:

- **Automatisch spielen:** Tests steuern Klecks über simulierte Eingaben. Sie prüfen Sprunghöhen, Wellensprung, jeden Gegnertyp, Checkpoints, Speichern und Laden. Für jedes Level und den Boss gibt es einen Durchlauf vom Start bis zum Ziel, ohne Teleportieren.
- **Ansehen:** Mach Screenshots aus der echten Spielkamera, öffne sie und beurteile sie kritisch: Lesbarkeit, Beleuchtung, Durchdringungen, leere Stellen, abgeschnittener Text. Bei Animationen und Wellen nimm Bildfolgen. Verbessere und vergleiche erneut.
- **Leistung:** stabile 60 FPS bei 1920×1080 auf der RTX 3060, gemessen an der aufwendigsten Stelle jedes Levels.
- Testläufe sollen den Mauszeiger nicht einfangen und sich immer selbst beenden, auch bei Fehlern.

## Fertig ist es, wenn

- man das Spiel von Titelbild bis Abspann ohne Fehler durchspielen kann,
- alle Tests bestehen und Godot keine Fehler oder Warnungen aus unserem Code meldet,
- die FPS-Vorgabe gemessen eingehalten ist,
- eine Windows-Version unter `build/Wobble.exe` liegt und startet. Fehlen dafür die Export-Vorlagen, lade die offiziellen für Godot 4.8 herunter,
- eine kurze `README.md` Start, Steuerung und Projektaufbau erklärt.

Schreib mir am Ende kurz, wie ich das Spiel starte, was du geprüft hast, was nicht, und welche drei Dinge ich selbst beim Spielen besonders beurteilen soll. Sag offen, wenn etwas nicht fertig oder nicht überprüft ist.
