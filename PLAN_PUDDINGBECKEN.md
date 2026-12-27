# Puddingbecken (Level 2): Drehbuch und Bauplan

Das ist die gemeinsame Grundlage für alle, die an diesem Level bauen. Bestätigter Rahmen: ein **lineares, verspieltes Level nach dem Vorbild von Astro Bot**. Keine Quests, kein Dorf, kein Hafen. Am Konzept wird nichts geändert, ohne zu fragen.

**Die Latte (Worte des Auftraggebers):** „In diesem Level sollst du über bisherige Grafik etc. hinausgehen. Ich will ein Spiel sehen, welches gleichauf mit anderen Spielen dieses Genres ist, wie Astro Bot, Sackboy, Mario Odyssey, und das in jedem Aspekt.“ Und zum alten Rohbau: „Die Mechaniken sind gut. Aber das ist kein Level, das fühlt sich an wie ein Showcase. Die Atmosphäre stimmt nicht, es gibt nichts anderes zu tun, außer ins Ziel zu kommen.“

Wer hier baut, fragt sich bei jedem Bild und jedem Handgriff: Würde das in einem gekauften Spiel dieses Genres so stehen? Wenn nein, ist es nicht fertig.

---

## 1. Die Welt: eine riesige Etagere

Alles spielt auf einer gewaltigen Porzellan-Etagere über einem Meer aus Zuckerwatte-Wolken. Zwei Schüsseln stehen untereinander:

- **Obere Schüssel** (Meeresspiegel `y = 90`): Abschnitte 1 bis 3. Mitte (0, 90, −180), Radius 230.
- Durch den Ausguss am Rand stürzt der Pudding als **Stromschnelle** hinab (Abschnitt 4).
- **Untere Schüssel** (Meeresspiegel `y = 40`): Abschnitte 5 bis 10. Mitte (0, 40, −1560), Radius 620. Beim Zurückschauen sieht man die obere Schüssel und den Fall: Man merkt, wie weit man gekommen ist.

Der Weg läuft nach −Z. Seitlich begrenzen ihn Riffe und Bänke, die oben mit dicken Sahnetupfen besetzt sind wie der Rand einer Torte. Diese Ränder sind echte Wände, man sieht aber darüber hinweg bis zum Schüsselrand.

**Ein Tag vergeht:** Abschnitt 1 am strahlenden Vormittag, der Walritt im Abendlicht, der Boss in der Dämmerung, das Ziel unter Sternen.

**Ein Gesetz:** Die ganze Welt ist immer entweder **fest** (Vanillepudding, man läuft darauf) oder **flüssig** (klare Limonade, man taucht). Kippt Klecks, kippt alles, bis zum Horizont. Was im Meer schwimmt, springt oder sprudelt, bleibt beim Festwerden stehen.

| Zustand | Klecks | Welt |
|---|---|---|
| flüssig | schwimmt frei, Schub, Druckstoß, Sprung aus dem Wasser (3 m) | Strömungen, Fontänen, Fische, Blasen leben |
| fest | läuft, springt, stampft Wellen, surft, Wellensprung (bis 5,6 m) | alles erstarrt und wird Turm, Treppe, Brücke |

Beim Festwerden schießt Klecks von überall wie ein Korken an die Oberfläche. Beim Flüssigwerden bricht er ein.

### Karte und Nähte

Fertige Zahlen stehen in `scripts/becken/karte.gd`. Jeder Abschnitt beginnt genau an seiner Naht und endet an der nächsten.

| Nr | Abschnitt | Bereich (z) | Beginn | Zustand am Beginn |
|---|---|---|---|---|
| 1 | Auf der Haut | +20 … −110 | (0, 90, 14) | fest, ohne Glocke |
| 2 | Einbruch | −110 … −215 | (0, 90, −104) | fest, ohne Glocke |
| 3 | Fontänenriff | −215 … −400 | (0, 84, −215) | flüssig |
| 4 | Strömung | −400 … −960, fällt von 90 auf 40 | (0, 90, −400) | frei |
| 5 | Versunkene Konditorei | −960 … −1090 | (0, 34, −965) | flüssig |
| 6 | Krawallkuchen (Abzweig) | um (75, 40, −1090) | (44, 42, −1076) | fest |
| 7 | Im Wal | Maul bei (0, 38, −1165), Bauch bei (2000, 40, 0) | (44, 42, −1076) | frei |
| 8 | Walritt | −1200 … −1930 | auf dem Walrücken | – |
| 9 | Der eingefrorene Sprung | −1930 … −1985 | (0, 40, −1930) | flüssig |
| 10 | Baron Blubber, Strudel, Ziel | Mitte (0, 40, −2060) | (0, 66, −1985) auf dem Zuckerwall | frei |

---

## 2. Die zehn Abschnitte

Für jeden Abschnitt gilt: eine klare Hauptidee, ein Aufbau (zeigen → üben → Dreh → Belohnung), alle 10 Sekunden etwas Neues zu sehen oder anzufassen, und nie zwei gleichartige Momente hintereinander. Richtwert je Abschnitt 60 bis 100 Sekunden beim ersten Spielen.

### 1 · Auf der Haut (locker, Vormittagssonne)
Klecks rutscht aus einer Riesenkelle und plumpst auf die Puddinghaut. Die ganze Fläche schwabbelt, alles darauf hüpft mit.
- **Puddingblasen** wölben sich aus der Haut und platzen beim Draufspringen: hoher Hüpfer, Talerregen.
- **Kirschkegeln:** eine große Kirsche, sechs Waffelröllchen. Schneebesen drauf, alle Neune, Fanfare.
- **Der Buckel:** Der Gummiwal schwimmt unter der Haut durch und wölbt sie zum wandernden Hügel. Wer daraufsteht, wird mitgetragen und über den Löffelbiskuit-Zaun geschleudert. Wer lieber selbst stampft, schafft es mit dem Wellensprung.
- **Dünne Haut:** glasige Stellen, unter denen es leuchtet. Wer darauf stehen bleibt, bricht kurz ein und wird von einer Limonadenfontäne hochgeworfen. Kostet nichts, macht Spaß und kündigt Abschnitt 2 an.
- Erste Gummidrops. Am Ende die Törtcheninsel mit dem Zauberofen.
- **Versteck 1:** oben auf dem Stiel eines Riesenlöffels, der aus dem Pudding ragt.

### 2 · Einbruch (staunen, Türkis und zitronengelbe Lichtstrahlen)
Der Ofen gibt Klecks die Taucherglocke und schießt ihn auf die dünne Haut. Risse laufen los, eine Sekunde Stille, dann reißt sie. Er sinkt durch Lichtstrahlen in eine riesige Unterwasserwelt. Der Wal gleitet über ihn hinweg, schaut ihn an, blinzelt, singt und schwimmt voraus.
- **Lagune:** ruhig zum Ausprobieren. Muscheln, Blasensäulen, Anemonen, die sich einziehen, ein Fischschwarm, der sich zum Pfeil formt, wenn man nicht weiterweiß.
- **Der Wal macht es vor:** Er schlägt mit der Schwanzflosse, das Meer wird fest, Klecks ploppt nach oben. Noch ein Schlag, wieder flüssig. Danach kann es Klecks selbst.
- **Zwei Schlösser, die jeder sofort liest:** ein starker Gegenstrom unter einer Waffelbrücke (→ fest machen, drüberlaufen) und eine hohe Waffelwand (→ flüssig machen, drunter durch).
- **Versteck 2:** in der Höhle unter der Ofeninsel, also rückwärts vom Weg.

### 3 · Fontänenriff (knifflig, helles Kandisriff in Bernstein, Pink, Weiß)
Terrassen aus Kandis wie Sinterbecken, aus denen Limonade sprudelt.
- **Eine Fontäne:** Sie trägt Klecks hoch, oben fest machen, auf die Terrasse steigen.
- **Drei Fontänen** im Wechsel: im richtigen Moment werden sie zur Treppe.
- **Der Fischzug** springt im Regenbogen über die nächste Mauer. Eingefroren läuft man über die kichernden Fische.
- **Die eigene Woge:** Druckstoß an der Oberfläche, erstarren lassen, über den Kamm hinauf.
- **Dreh, die Fontänenorgel:** fünf Fontänen, die zur Musik auf- und abtanzen wie Orgelpfeifen. Wer den richtigen Akkord einfriert, hat die Treppe.
- **Goldene Krabbe:** flüssig zu schnell, fest sitzt sie fest. Viele Taler.
- **Versteck 3:** im Nest über der höchsten Orgelpfeife.
- Am Ausguss am Ende: Blick hinab auf die ganze untere Schüssel mit Konditorei, Wal und Zuckerwall.

### 4 · Strömung (schnell, Schlucht aus Schichttorte)
Eine Stromschnelle mit zwei Spuren übereinander: **flüssig** reißt der Strom Klecks unter Wasser mit, **fest** ist dieselbe Strecke eine Bobbahn. Tempo etwa 18 m/s. Hier genügt **ein Tipp auf Stampfen** zum Kippen, ohne Zeitlupe.
- Zuckerstangen-Schranken knapp über der Bahn: drunter durch. Gitter und Igel im Strom: obendrüber. Taler zeigen die richtige Spur, der Wechsel liegt auf dem Takt der Musik.
- Eingefrorene Wellen sind Schanzen, Schokoröhre mit Leuchtringen, Weggabelung.
- **Dreh:** Eine riesige Kaugummikugel rollt hinter Klecks her, die Kamera schaut ihm entgegen.
- **Schluss:** Absprung über den Wasserfall, ein langer Flug über die untere Schüssel, Taler im Bogen, Platsch.

### 5 · Versunkene Konditorei (Rätsel, Seitenansicht wie ein Puppenhaus)
Nachtblau und Violett, warme Lampen in den Fenstern. Die Wand zur Kamera fehlt. In jedem Raum steht Pudding bis zu einem eigenen Pegel, darüber ist Luft.
- **Laden:** Eine Riesenbeere steckt am Grund. Druckstoß löst sie, sie steigt auf und schwimmt. Fest machen, und sie ist die Stufe zur Tür.
- **Backstube:** Der Pegel steigt und fällt wie Ebbe und Flut. Fest machen bei Flut bringt einen zur hohen Tür.
- **Lager:** beides zusammen. Beere mit Druckstößen unter die Tür schieben, Flut abwarten, fest.
- **Uhrturm (Dreh):** Die Limonade steigt immer weiter, Zahnräder drehen sich, unten schäumt es. Hinauf und durch den Schornstein hinaus wie ein Sektkorken.
- Zum Spielen: Grammofon, Tortenkarussell, Kuckucksuhr, Macaron-Klavier.
- **Versteck 4:** ein Durchgang am Boden, den nur die Ebbe freigibt.

### 6 · Krawallkuchen (Kampf, freiwillig)
Rote Samttorte mit Gong, Scheinwerfern und einem Publikum aus Gummibärchen. Drei Wellen Gegner. Flüssig sinken sie ein, fest stecken sie bis zum Bauch, dann kickt der Schneebesen sie wie Pucks übers Eis in die anderen. Belohnung: Taler, Zutaten, Herz, Jubel.

### 7 · Im Wal (Überraschung, Magenta, Violett, leuchtendes Cyan)
Der Wal gähnt und schluckt Klecks mit einem Schwall Fische. Im Bauch leuchtet alles im Herzschlag, dort liegt lauter Verschlucktes (Teekanne, Gummistiefel, Rettungsring, Straßenschild).
- **Der Stoß springt:** In festem Pudding stecken Perlen. Trifft die Welle eines Stampfers eine Perle, klingt sie und schickt ihre eigene Welle weiter. Die Kette kitzelt den Wal, eine Klappe geht auf.
- **Lücke:** Eine Perle treibt im Kreis. Im richtigen Moment fest machen, dann stampfen.
- **Magenbitter** (kleine Gegner) verschlucken Wellen: erst wegputzen.
- **Dreh:** Die letzte Kette läuft als Spirale rund ums Herz nach oben: „Ha … haa … HATSCHI!“ Klecks fliegt aus dem Blasloch in den Abendhimmel und landet auf dem Rücken.

### 8 · Walritt (genießen, Abendsonne)
Etwa eine Minute auf dem Rücken des Wals. Links und rechts lenken, Springen lässt ihn springen, Stampfen lässt ihn tauchen. Jeder Taler liegt auf dem Takt und ist eine Note: Wer alle nimmt, spielt die Melodie. Fliegende Fische springen mit, Möwen aus Marshmallow, ein Donut als Reifen, ein Waffel-Leuchtturm. Zusammenstöße kosten nur die Serie, kein Herz. Am Ende der Zuckerwall und dahinter das Lachen des Barons.

### 9 · Der eingefrorene Sprung (Höhepunkt)
Der Zuckerwall ist 26 m hoch, für jeden Sprung zu hoch. Der Wal nimmt Anlauf und springt in Zeitlupe daran hoch, das Wasser steht als Krone um ihn. **Jetzt** fest machen: Das ganze Meer, die Krone und der Wal erstarren mitten in der Luft zu einer gewaltigen Skulptur. Klecks klettert über Spritzer, Flosse und Rücken bis zur Nase und auf den Wall. Der Wal schaut ihm nach. Oben: der Blick zurück über das ganze Level.
- **Versteck 5:** auf der Spitze der Schwanzflosse.

### 10 · Baron Blubber (Boss) und der Strudel
Ein aufgeblasener Kugelfisch-Baron mit Zylinder, Monokel und Schnurrbart hat das Becken zugestöpselt und sitzt auf dem Tortenteil. Drei Phasen, jede prüft etwas Gelerntes:
1. **Timing:** Er springt aus der Limonade, um Klecks zu zerquetschen. In der Luft fest machen, er steckt fest, auf den Zylinder stampfen.
2. **Drunter und drüber:** Er saugt alles an (→ fest) und bohrt sich dann von unten durch die Haut (→ flüssig). Seine Stacheln mit dem Druckstoß zurückschicken.
3. **Kette und Welle:** Er bläht sich riesig auf und rollt. Eine Stampfwelle zündet die Kette aus Knallperlen um ihn herum.
Er verliert die Luft, saust durch die Gegend und reißt den Stöpsel heraus. Das Becken läuft ab, Klecks **surft den Strudel hinunter** ins Ziel. Alle, die man unterwegs getroffen hat, feiern mit.

### Überall
Fünf Mini-Konditoren (oben genannt), eine goldene Krabbe, Bonbongläser, Zutaten, Zuckerrausch. Mindestens zwei Spielereien je Abschnitt, die nichts bringen außer Freude. Schwierigkeitsgrade wirken wie im restlichen Spiel (`balance.gd`): Gemütlich großzügige Zeitfenster, Meisterbäcker knapp.

### Die Gummibande (Gegner)
Wenige, klare Begegnungen, alle an einer Stelle verteilt: `scripts/becken/bande_orte.gd`. Dazwischen bleibt Ruhe.
- **Gummi** hüpft auf Klecks zu, **Kanonier** schießt Marmelade im Bogen (Ring zeigt das Ziel, Schneebesen schlägt sie zurück, er flieht vor Nähe), **Rowdy** plumpst im flüssigen Meer in seinen Schwimmreifen und steckt, wenn es fest wird: dann ist er ein Puck.
- **Strampler** treiben auf der Bobbahn und vor dem Wal, man kegelt sie um. Das kostet nichts.
- 1: einer allein, dann drei mit Kanonier · 2: zwei Rowdys über der Strömung · 3: Terrasse 1 und 4 · 4 und 8: Strampler · 5: Rowdy im Laden, zwei Quallen · 7: drei Rowdys vor dem Wal · 9: zwei vor der Wasserkrone.
- Augen, Fäuste und Rufe: `scripts/enemies/bande_leben.gd`. In Szenen greift niemand an.

### Klecks
Schub (Springen halten) trägt 4,2 m hoch, der Wellensprung bleibt mit rund 7 m klar stärker. Dazu Düsenstoß (rechte Maustaste, Strg, RB) und langer Kreisel (Schneebesen halten). `scripts/becken/lehre.gd` zeigt die Taste erst, wenn sie hilft, und nur bis zum ersten Benutzen. Hindernisse, die den Wellensprung brauchen, müssen höher als 4,9 m sein (Probe `b01-flug-58`).

---

## 3. Regie

**Zeigen statt schreiben.** Keine Dauertexte am unteren Rand. Was zu tun ist, zeigen Formen, Taler, Licht, der Wal und die Fische. Tastenbilder erscheinen nur als kleine Blase neben Klecks, wenn etwas zum ersten Mal gebraucht wird oder jemand hängen bleibt (`level.tip_icon(...)`), und verschwinden sofort nach dem ersten Erfolg.

**Kamera.** Normal die Folgekamera. Wer die Kamera nicht anfasst, wird vom Weg (`Abschnitt.path`) sanft in die richtige Richtung gedreht. Szenen dauern höchstens vier bis sieben Sekunden, danach sofort wieder Kontrolle; ein Tastendruck kürzt ab. Andere Perspektiven (Seite, von oben, entgegen) sind erwünscht, wenn sie lesbar bleiben.

**Fair.** Alles Gefährliche kündigt sich an. Neustart unter zwei Sekunden. Nie eine Sackgasse, aus der man nicht herausfindet. Wer lange festhängt, bekommt Hilfe von Fischschwarm oder Wal.

**Farbdrehbuch**

| Abschnitt | Grundstimmung | Akzente |
|---|---|---|
| 1 Haut | kräftig blauer Himmel, Vanille `#FFD36B`, Sahne `#FFF6E3` | Himbeere `#F0386B`, Minze `#35C7A6`, Karamell `#C9741E` |
| 2 Einbruch | Türkis `#2FD0C4` nach Tiefblau `#0B4F8A` | Lichtstrahlen `#FFF2A8`, Koralle `#FF7D8F`, Mango `#FFB03A`, Flieder `#B58CFF` |
| 3 Fontänen | sonniges Türkis, weiße Terrassen | Bernstein, Pink, Eisblau |
| 4 Strömung | Petrol und weißer Schaum | Schichttorte braun/creme/kirschrot, Warnfarbe Orange |
| 5 Konditorei | Nachtblau `#16245C`, Violett `#4A2F86` | Lampen `#FFC46B`, ausgeblichenes Mint und Rosa |
| 6 Krawall | Samtrot `#B3122E` | Gold, Creme, Scheinwerfer |
| 7 Im Wal | Magenta `#D6337C`, Violett `#5B1E8C` | leuchtendes Cyan `#5CF2E3` |
| 8 Walritt | Orange `#FF9A4D`, Rosa `#FF6F91`, violetter Himmel | Goldglitzern |
| 9 Sprung | tiefe Sonne, Goldkanten | Zuckerwall weiß-rosa, blaue Schatten |
| 10 Boss | Indigo `#2A1E6B`, leuchtendes Türkis | Giftlila und Orange, am Ende Sterne und warmes Licht |

---

## 4. Stil

- **Formen:** weich, prall, glatt modelliert, klare Silhouette. Keine nackten Quader, Zylinder oder Kugeln als Endergebnis, keine großen einfarbigen Flächen ohne Struktur.
- **Drei Größenstufen in jedem Bild:** große Form (Riff, Torte), mittlere Form (Kandis, Korallen, Waffeln), kleine Form (Streusel, Zuckerkristalle, Poren). Ein Bild ohne kleine Form wirkt leer.
- **Material erkennt man sofort:** Fruchtgummi leuchtet durch, Kandis ist kantig und klar, Biskuit porig, Waffel gerippt, Sahne matt, Karamell spiegelt.
- **Licht:** eine klare Hauptlichtrichtung, warmes Licht gegen kühle Schatten, helle Kanten. Wichtiges ist heller oder wärmer als seine Umgebung.
- **Alles reagiert:** Pflanzen biegen sich, Fische weichen aus, Kleinkram kullert, Glocken klingen. Wenn Klecks etwas berührt, tut es etwas.
- **Niedlich, nicht kitschig.** Augen sind groß und schauen Klecks an.
- Keine Marken, Figuren, Musik oder Level aus anderen Spielen. Alle Bilder, Modelle und Töne entstehen im Projekt.

---

## 5. Technik

Godot 4.8, GDScript, 120-Hz-Physik mit Interpolation, Forward+. Alles wird im Code gebaut. Bezeichner englisch, Kommentare deutsch und knapp.

### Dateien des Levels
```
scripts/becken/karte.gd        Zahlen: Höhen, Nähte (class_name Karte)
scripts/becken/becken.gd       das Level (class_name Becken), Szene raum_puddingbecken
scripts/becken/abschnitt.gd    Grundlage der Abschnitte (class_name Abschnitt)
scripts/becken/a01_haut.gd …   je Abschnitt eine Datei, ohne class_name
scripts/becken/meer.gd         das Meer (class_name Meer extends Sea)
scripts/becken/lichtwelt.gd    Himmel, Licht, Nebel, Stimmungen (class_name Lichtwelt extends WorldLook)
scripts/becken/konfekt.gd      gebackene Modelle und Gelände einsetzen (class_name Konfekt)
scripts/becken/…               weitere gemeinsame Bausteine
shaders/becken/                Shader des Levels, wasser.gdshaderinc = Kaustik und globale Werte
models/becken/                 gebackene Modelle (.res), erzeugt von tools/baecker (C#)
audio/klang/                   gebackene Töne, audio/becken_*.res Musik, erzeugt von tools/klang (C#)
tests/becken/                  Bots je Abschnitt
```

### Handwerkszeug
Alles über `bash tools/werk.sh …` (Hilfe ohne Angaben). Ein Schloss sorgt dafür, dass sich Import und Bildratenmessung nicht in die Quere kommen.

### Fallen, die schon Zeit gekostet haben
- Neue `class_name` kennt Godot erst nach `werk.sh import`. Wo es geht, stattdessen `preload` oder innere Klassen.
- Physikinterpolation ist an: Bewegen in `_physics_process`; wer in `_process` bewegt, setzt `physics_interpolation_mode = OFF`. Nach einem Versetzen `reset_physics_interpolation()`.
- Zeit für Animationen ist `Waves.time` (hält in der Pause an), für Anzeige und Kamera echte Zeit (`delta / Engine.time_scale`).
- `Walkable.all` wird je Schritt oft durchlaufen: wenige, große Flächen statt vieler kleiner. Feste Körper (Trimesh) tragen Klecks auch ohne `Walkable`, aber ohne Wellen.
- Der Lint behandelt Warnungen als Fehler (`tests/lint.gd`), z. B. verdeckte Namen, ungenutzte Werte.
- Shader, die Wellen brauchen, mit `Waves.register(material)` anmelden und beim Verlassen abmelden. Die Formel im Shader muss der Logik gleichen.
- Nach dem Versetzen aus dem Wasser: `player.place()` benutzen, nicht `global_position`.
- Zeitlupe läuft über `Juice.pace()`, Trefferpausen über `Juice.freeze()`.

### Budget (1920×1080, RTX 3060 Laptop)
60 FPS mit Luft: im Mittel unter 10 ms, die langsamsten 2 % unter 16,7 ms. Pro Blick höchstens etwa 2 Mio. Dreiecke samt Schatten und 1500 Zeichenaufrufe. Viele Gleiche immer als `MultiMesh`. Kleinkram wirft keinen Schatten. Nur der aktuelle Abschnitt und seine Nachbarn rechnen und werden gezeichnet.

---

## 6. Regeln für die Arbeit

1. **Nichts herunterladen**, nichts hochladen, nichts pushen. Keine Pakete aus dem Netz, auch kein NuGet.
2. **Nur eigene Dateien ändern.** Wem was gehört, steht im Auftrag. Wer an einer fremden Datei etwas braucht, schreibt es in seinen Schlussbericht oder fragt.
3. **Kein Commit** durch Helfer, das macht die Bauleitung.
4. Alte Räume (`raum_becken`, `raum_kipp`, `raum_hafen`) und Level bleiben, wie sie sind. Laufen, Springen und Wellen ohne Verwandlung bleiben exakt gleich. Vorhandene Töne bleiben.
5. Spielstände unter `%APPDATA%\Godot\app_userdata\Wobble\` nicht anfassen. Fremde Prozesse (Roblox, Wobble.exe) nie beenden, nur selbst gestartete.
6. Der Rechner wird nebenher benutzt: höchstens zwei eigene Godot-Prozesse gleichzeitig, Fenster nur außerhalb des Bildschirms (macht `werk.sh`), jeder Lauf unter 70 Sekunden und mit Zeitlimit.
7. Kein Platzhalter bleibt stehen. Was nicht fertig wurde, steht ehrlich im Schlussbericht.

## 7. Prüfen

- `werk.sh lint datei…` nach jeder Änderung.
- Bot je Abschnitt in `tests/becken/`: läuft ohne Versetzen von der Naht zur nächsten, auf allen drei Graden.
- Bilder aus der Spielkamera, kritisch ansehen, verbessern, wiederholen. Mindestens drei Runden je Abschnitt.
- Bildrate zuletzt und allein.

## 8. Einen Abschnitt bauen

Datei `scripts/becken/aNN_name.gd`, `extends Abschnitt`, ohne `class_name`. `Becken` lädt sie von selbst, ruft einmal `build()` und danach `enter()/leave()` (Klecks kommt, geht), `wake()/sleep()` (sichtbar oder nicht), `restart()` (alle Herzen verloren). Alles in Weltkoordinaten. Wiederkehrende Dinge als eigene Klassen in `scripts/becken/` (Dateiname sagt, was es ist), Innenleben eines Abschnitts als innere Klassen.

**Was schon da ist und benutzt wird**
- `Abschnitt`: `lay_path(punkte)` (führt Kamera, Fischschwarm und Tests), `fern` (Knoten, der immer sichtbar bleibt: Gelände, Silhouetten), `coin`, `coins`, `spill`, `rast` (Rückkehrpunkt), `konditor`, `wall` (unsichtbarer Kasten), `guide_yaw`.
- `Becken` (als `level`): `player`, `camera`, `hud`, `look` (`Lichtwelt`), `sea_high`, `sea_low`, `is_solid()`, Signal `tipped(solid)`, `play_scene(sekunden, kamera, opt)` für kurze Szenen, `show_key(aktion, art)` für das Tastenbild, `settle(solid)`.
- `Meer`: kippt immer die ganze Welt. `Meer.tip_world(solid, von)` für Dinge, die selbst kippen (der Wal). `swells` (eigene Wogen im Flüssigen), `skin` (begehbare Haut, trägt Wellen und Gegner), `bumps` (wandernde Buckel), `thin` und `round_holes` (dünne Haut, Löcher), `dry` (hier ist kein Meer), `Meer.room(größe, fest)` (Zimmer unter Wasser mit eigenem Pegel). Was im Meer steckt und erstarren soll: Gruppe `tippy`, Eigenschaft `sea`, Funktionen `tip(solid)` und `cork_to(pos)`, Vorbild `scripts/world/tip_things.gd`.
- `Fahrt` (führt Klecks, `begin/finish/drive/pose`), `Bahn` (Raumkurve mit Querneigung), `Fluss` (Doppelspur-Fahrt).
- `Wal`: Schnittstelle in `scripts/becken/wal.gd`, wird von einem eigenen Helfer schön gemacht.
- Kamera: `level.camera.stage` (freie Regie je Bild), `ViewZone` (Seitenansicht, von oben, Blick auf etwas).
- Getestete Vorlagen aus früheren Räumen, zum Übernehmen und Verbessern, nicht zum Ändern: `tip_things.gd` (Fontäne, Fischzug), `pudding_things.gd` (Beere, Perle, Glocke …), `dive_things.gd` (Muschel, Blase, Strömung, Schwarm), `hafen_wal.gd` (eingefrorener Walsprung, begehbar, Spritzkrone), `room_kipp.gd`, `room_becken.gd`, `room_hafen.gd`, `pirat.gd`, `brawl.gd`, `blubber.gd` und die Testspieler in `tests/proben.gd`.

**Zwei Runden.** *Runde 1, Spiel:* der ganze Ablauf spielbar mit einfachen Formen (`Kit`), richtigen Maßen, Regeln, Kamera, Szenen, vorhandenen Tönen, Testspieler. Erst wenn es Spaß macht und lesbar ist, kommt *Runde 2, Gestalt:* modelliertes Gelände und Figuren (`Konfekt`, `tools/baecker`), Material, Licht, Effekte, neue Töne (`tools/klang/LIESMICH.md`), Musik, Spielereien, Feinschliff.

**Gemeinsame Dateien** (`player.gd`, `dive_form.gd`, `follow_camera.gd`, `hud.gd`, `becken.gd`, `abschnitt.gd`, `karte.gd`, `meer.gd`, `fluss.gd`, `probe.gd` …) ändert nur, wer sie besitzt. Wer etwas braucht, schreibt der Bauleitung (SendMessage an `main`) und arbeitet inzwischen an etwas anderem weiter.

**Tests je Abschnitt** in `tests/becken/tNN.gd` (`extends BeckenProbe`, siehe `probe.gd`): `weg` mit Grad 0 bis 2 läuft mit echten Tasten ohne Versetzen von der Naht bis zur nächsten; `ahnungslos` drückt sinnvoll, aber ohne Wissen, und darf nicht stecken bleiben; `wild` drückt zufällig und darf nichts kaputt machen; dazu gezielte Prüfungen der Mechaniken. `spots()` für Bilder und Bildrate.
Aufrufe: `werk.sh bot b03-weg-1`, `werk.sh bild b03-views b03-weg-1-bild`, `werk.sh tempo b03-tempo`, `werk.sh bogen name bild1 …`.
