# Auftrag: Wobble abwechslungsreicher, tiefer und fordernder machen

Projekt: `C:\Users\david\wobble` (Godot 4.8, GDScript). Das Spiel ist im Feinschliff und
spielbar: Backstube, Wackelwiese, Puddingbecken, Sirupfälle, Mini-Boss. Lies zuerst README.md,
PROMPT.md, `scripts/levels/level.gd` sowie `scripts/player/`, `scripts/enemies/` und
`scripts/world/`, und sieh dir die Bilder in `shots/` an.

## Mein Feedback nach dem Spielen

**Gut, bitte so lassen:** Wellenphysik, Wellensprung und Soundeffekte. Neue Töne nur für neue
Dinge, im selben Stil.

**Zu eintönig:**
- Man macht in jedem Level von Anfang bis Ende dasselbe. Neue Materialien und Gegner ändern dara zu wenig.
- Fast jeder Ort hat dieselbe Form: runde Gelee-Inseln, die hintereinander über einem Meer
schweben. Die Level unterscheiden sich vor allem in der Farbe.
- Es fehlen Momente, von denen man danach jemandem erzählt.

**Zu einfach:** Gegner und Boss fordern mich nicht.

**Kein Grund zu kämpfen:** Man kann an Gegnern einfach vorbeilaufen. Besiegt man sie, gibt es nur
drei Taler, und Taler sind zu nichts gut. Das Weiterkommen soll trotzdem nicht ständig davon
abhängen, alle Gegner zu besiegen. Kämpfen soll sich lohnen, weil man dadurch einen Vorteil
bekommt oder etwas sammelt.

---

# Teil A: Jedes Level bekommt seine eigene Verwandlung

Vorbild ist das Prinzip von Astro Bot: Jedes Level hat eine Besonderheit, die das Spielen kurz
völlig verändert. Mal schießt man mit einem Bogen, mal steckt man in einem Affenanzug, mal taucht
man. Übernimm dieses Prinzip, aber nicht diese Fähigkeiten, Figuren oder Level.
## Verwandlungsöfen

Klecks ist Konditor. In jedem Level steht ein Verwandlungsofen: Klecks springt hinein, es rumpelt
und dampft, und er kommt mit einer neuen Fähigkeit wieder heraus. Sie gehört nur zu diesem Level
und prägt etwa zwei Drittel davon.

Für jede Verwandlung gilt:
- **Sie ändert, wie man sich bewegt oder denkt**, nicht nur, wie Klecks aussieht.
- **Sie hat eine eigene Verbindung zur Welle.** Die Welle bleibt das Herz des Spiels, bedeutet
aber in jedem Level etwas anderes.
- **Sie verändert auch das Kämpfen.** Bekannte Gegner besiegt man damit auf neue Art.
- **Man versteht sie in 20 Sekunden ohne Erklärtext** und entdeckt später noch etwas Neues an
ihr.
- **Sie hat eigene Silhouette, Animation, Geräusche** und eine eigene Reaktion der Welt.
- **Sie benutzt die vorhandenen Tasten.** Nur beim Zielen kommt etwas dazu.

## Die Level

Die drei vorhandenen Level werden umgebaut, drei kommen dazu. Gute vorhandene Abschnitte dürfen
bleiben.

### 1. Wackelwiese: Bonbonkugel
Die erste Hälfte lehrt weiterhin Laufen, Springen und den Wellensprung. Danach steckt Klecks in
einer großen, durchsichtigen Bonbonkugel.
- **Spielen:** Rollen mit Schwung, Hänge hinunter, durch Loopings und Halfpipes, durch Keksmauekrachen. Streusel bleiben kleben, die Kugel wird größer und durchbricht dickere Wände.
- **Welle:** Stampfen in der Kugel ergibt einen Aufprall. Wellen sind Rampen und geben Tempo.
- **Kampf:** Gegner wie Kegel umrollen. Harte Gegner brauchen Schwung oder Größe.
- **Ort:** eine zusammenhängende Hügellandschaft mit Tälern und Bahnen statt einzelner Inseln.   - **Höhepunkt:** Abfahrt, bei der eine noch viel größere Kugel hinter Klecks herrollt.

### 2. Puddingbecken: Taucherglocke
Klecks bekommt eine Zuckerglas-Glocke und taucht unter die Oberfläche in eine Limonadenwelt.
- **Spielen:** freies Schwimmen in alle Richtungen, Strömungen, Luftblasen zum Hineinschlüpfen
und Hochtragen. Kein stressiger Luftvorrat.
- **Welle:** Stampfen wird zur kugelförmigen Druckwelle. Sie öffnet Muscheln, schiebt Blasen und
Fruchtstücke an und scheucht Fischschwärme aus Weingummi auf.
- **Kampf:** Gegner mit Druckwellen in Strömungen, Stacheln oder ineinander schieben.
- **Ort:** Oberfläche, Riff aus Kandis, versunkene Konditorei zum Durchschwimmen.
- **Höhepunkt:** Ein riesiger, freundlicher Gummiwal zieht vorbei. Man schwimmt durch ihn
hindurch und reitet auf ihm zurück an die Oberfläche.

### 3. Sirupfälle: Karamell-Lasso
Der Schneebesen schießt einen Karamellfaden.
- **Spielen:** an Haken schwingen und mit Schwung loslassen, Hebel ziehen, sich an Wände ziehen
und daran hochlaufen.
- **Welle:** Sie läuft auch durch gespannte Fäden und Sirupvorhänge. Wer im richtigen Moment
loslässt, wird weit geschleudert.
- **Kampf:** Gegner einfangen, herumwirbeln und auf andere werfen, Schilde wegreißen.
- **Ort:** eine senkrechte Schlucht, die man umrundet und hinaufklettert. Die Rutschpartie bleibt
als Belohnung.
- **Höhepunkt:** Der Wasserfall kippt. Man schwingt an herabstürzenden Teilen nach oben.

### 4. Zuckerwattehimmel (neu): Windbeutel
Klecks steckt in einem Windbeutel, der sich mit Luft füllt.
- **Spielen:** aufblasen und steigen, Luft ablassen und wie ein losgelassener Ballon
davonschießen, in Aufwinden gleiten.
- **Welle:** Stampfen lässt Wolken aufquellen. Wellen werden zu Aufwind, der Klecks und schwere
Dinge trägt.
- **Kampf:** Gegner ansaugen, wegpusten oder von Wolken schubsen, während sie dasselbe versuchen.- **Ort:** offener Himmel mit frei wählbarer Reihenfolge: Drei Windmühlen müssen wieder laufen.
- **Höhepunkt:** Flug durch ein Gewitter aus Brausepulver bis über die Wolken in die Abendsonne.

### 5. Lakritzmine (neu): Knisterlampe
Es ist dunkel. Klecks hat eine Lampe aus Knisterzucker und sieht nur seine nächste Umgebung.
- **Spielen:** Rätsel und Erkunden in ruhigerem Tempo. Knisterspuren entzünden, Loren fahren.
- **Welle:** Sie ist hier das Echo. Wo sie entlangläuft, leuchten Kristalle, verborgene Wege und
Gefahren kurz auf. Man merkt sich, was man gesehen hat.
- **Kampf:** Lichtscheue Gegner lauern im Dunkeln. Nur ihre Augen und das Echo verraten sie. Man
treibt sie mit Licht in Fallen.
- **Ort:** Gänge, Hallen und Schächte, also Innenräume mit Decke und Wänden. Geheimnisvoll und
gemütlich, nicht gruselig.
- **Höhepunkt:** Lorenfahrt durch eine Kristallhalle, die mit jeder Welle im Takt der Musik
aufleuchtet.

### 6. Eisgipfel (neu): Spritzbeutel
Klecks trägt einen Spritzbeutel, mit dem man zielt und schießt.
- **Spielen:** Zielen mit rechter Maustaste oder LT, schießen mit linker Maustaste oder RT. Sahne
trifft Zielscheiben und wird auf markierten Flächen zu Stufen, Brücken und Sprungkissen. Man
baut sich den Weg selbst.
- **Welle:** Sie bricht Eis auf und schleudert Dinge hoch, die man in der Luft trifft.
- **Kampf:** Schwachstellen treffen, Gegner in Sahne einpacken und als Trittstein benutzen.
- **Ort:** ein Berg mit Steilwänden, Eishöhle und Gipfel, dazu glattes Eis unter den Füßen.
Zielen geht mit Controller und Maus gut, mit dezenter Zielhilfe.
- **Höhepunkt:** Eine Schießbude im Schneetreiben, danach öffnet ein Meisterschuss den Gipfel.

## Mehr Abwechslung im Ablauf

- **Tempo wechseln:** In jedem Level gibt es ruhige, schnelle, knifflige und staunende
Abschnitte. Zwei gleichartige folgen nie aufeinander.
- **Überraschung:** Jede Verwandlung hat im letzten Drittel einen Dreh, der sie noch einmal neu
macht.
- **Orte unterscheiden:** Neben Farben auch Raumform, Licht, Wetter, Musik und Hintergrund. Am
Screenshot ohne Farbe muss man jedes Level erkennen. Runde schwebende Inseln sind nur noch eine
Form unter vielen.
- **Spielereien:** Pro Level mindestens fünf kleine Dinge, die nichts bringen und nur Freude
machen, etwa ein Gummibärchen-Chor, der bei Berührung singt.

---

# Teil B: Gegner, die fordern und sich lohnen

## Warum man kämpft

**1. Zuckerrausch, die Belohnung sofort.** Besiegte Gegner füllen eine Leiste, abwechslungsreiche
und schnelle Siege füllen sie stärker, ein Treffer kostet einen Teil. Ist sie voll, löst man den
Rausch selbst aus: Klecks glüht, ist etwa acht Sekunden lang schneller, jeder Stampfer schickt
eine riesige goldene Welle, und die Musik dreht auf. Er hilft im Kampf, öffnet aber auch rissige
Zuckerwände und Abkürzungen. So entscheidet man, wofür man ihn aufhebt.

**2. Zutaten und Rezepte, der Vorteil auf Dauer.** Jede Gegnerart hinterlässt eine eigene Zutat.
In der Backstube backt man daraus Leckereien und nimmt eine davon in ein Level mit. Beispiele:
- Herzkeks: ein zusätzliches Herz
- Doppelte Sahne: eine zweite Welle beim Stampfen
- Brausepulver: ein zweiter Sprung in der Luft
- Zuckerguss: fängt einen Treffer ab
- Honigmagnet: zieht Zutaten und Taler von weit her an

Acht bis zehn Rezepte genügen, jedes soll das Spielen spürbar verändern. Wer die Gegner auf
seinem Weg besiegt, kann sich ohne Wiederholen regelmäßig etwas Neues backen. Kein Rezept ist zum
Durchspielen nötig.

**3. Gegner als Werkzeug.** Manche Gegner sind nützlich, wenn man sie klug behandelt: Ein
angelockter Keksknacker rennt eine Mauer ein, ein Brummbonbon trägt einen höher, eine
Gummidrop-Welle spart einen eigenen Stampfer. Dahinter liegen Abkürzungen und Verstecke.

**4. Besondere Kämpfe.** Pro Level ein bis zwei freiwillige Arenen „Krawallkuchen“ mit mehreren
Wellen von Gegnern und einer großen Belohnung: ein Mini-Konditor oder eine seltene goldene Zutat.
Dazu taucht ab und zu ein flüchtender goldener Gegner auf, den man fangen kann.

**Weiterkommen:** An den meisten Gegnern darf man vorbeilaufen. Höchstens ein bis zwei Stellen
pro Level verlangen einen Sieg, und das sind inszenierte Höhepunkte. Die Belohnung soll
überzeugen, nicht die Sperre.

## Schwieriger, aber fair

- **Gegner arbeiten zusammen.** Mischungen, bei denen man entscheiden muss, wen man zuerst
angeht: Der Spritzer deckt den Knacker, das Brummbonbon treibt einen aus der Deckung. Greifen
viele an, wechseln sie sich ab, damit es lesbar bleibt.
- **Gegner verhalten sich klüger.** Sie weichen aus, täuschen an, umkreisen, springen über
schwache Wellen und bestrafen stures Wirbeln. Jede Art verlangt eine eigene Antwort.
- **Starke Varianten** ab der Mitte jedes Levels, an der Silhouette erkennbar, mit neuem
Verhalten statt nur mehr Leben. Beispiele: ein Gummidrop, der sich beim Platzen teilt, oder ein
Knacker, der nach dem Aufprall sofort wendet.
- **Neue Gegner:** pro neuem Level mindestens einer, der zur Verwandlung passt.
- **Ansteigende Kurve:** Level 1 darf freundlich beginnen. Ab Level 2 verliert man bei
unaufmerksamem Spiel Herzen, ab Level 4 muss man die Gegner wirklich lesen.
- **Fair bleiben:** Jeder Angriff wird sichtbar und hörbar angekündigt, nichts trifft von
außerhalb des Bildes ohne Warnung, nach einem Fehler geht es in unter zwei Sekunden weiter. Der
Anspruch entsteht durch Muster und Entscheidungen, nicht durch Lebenspunkte.

**Schwierigkeitsgrade**, jederzeit umschaltbar:
- **Gemütlich:** etwa so leicht wie jetzt
- **Normal** (Voreinstellung): deutlich fordernder als jetzt
- **Meisterbäcker:** für Leute, die es wissen wollen, mit dichteren Mustern und weniger Herzen

Sie ändern Verhalten, Tempo und Zusammenstellung der Gegner, nicht nur Zahlen.

## Bosse

**Zwischenbosse:** Level 2, 4 und 6 enden mit einem eigenen, kurzen Zwischenboss, den man mit der
jeweiligen Verwandlung besiegt. Jeder hat ein klar anderes Prinzip.

**Baronesse Baiser** wird zum echten Finale. Im Moment läuft jede Phase nach demselben festen
Ablauf, und sie ist danach bis zu neun Sekunden lang wehrlos. Neu:
- **Wechselnde Angriffe:** mindestens sechs, in unterschiedlicher Reihenfolge und Kombination.
Zum Beispiel versetzte Ringe, Täuschungen, Sahnestrahl zum Unterlaufen, Baiserregen, Helfer,  Griff nach Klecks.
- **Phasen, die alles ändern:** Die Sahneplatte bricht, kippt oder schmilzt, und die Baronesse
bewegt sich anders.
- **Kürzere Trefferfenster**, die man sich verdient. Wer einen Angriff kontert, etwa eine Bombe
zurückschlägt oder ihre Welle mit der eigenen auslöscht, öffnet ein Fenster früher.
- **Fairer Neustart:** Auf Gemütlich und Normal geht es nach einer Niederlage am Anfang der
aktuellen Phase weiter, auf Meisterbäcker von vorn.

**Schlussakt:** Sie frisst Backpulver und wächst über die Wolken hinaus. Klecks isst den Rest und
wächst ebenfalls. Zwei Riesen kämpfen über einer winzigen Keksstadt: Jeder Schritt lässt
Häuschen hüpfen, jeder Stampfer schickt eine gewaltige Welle durch die Landschaft. Kurz,
übermütig und spektakulär, als Belohnung nach dem schweren Kampf.

---
# Teil C: Tiefe und Backstube

- **Können zahlt sich aus:** Jede Verwandlung hat eine fortgeschrittene Technik, die nie erklärt
wird, aber Abkürzungen und Geheimnisse öffnet.
- **Verstecke:** Mindestens zwei der fünf Mini-Konditoren pro Level verlangen, die Fähigkeit auf
unerwartete Weise zu nutzen.
- **Meisterprüfungen:** Zu jeder Verwandlung gibt es einen kurzen, richtig kniffligen Zusatzraum
von 1 bis 2 Minuten, mit Bestzeit und Medaille. Eine letzte Prüfung verbindet alle sechs.
- **Klare Rollen beim Sammeln:** Zutaten bringen Vorteile durch Rezepte. Taler kaufen Kostüme und
Spielzeug, das sichtbar in der Backstube steht. Mini-Konditoren schalten Meisterprüfungen und
neue Rezepte frei.
- **Backstube:** Türen für alle Level, ein Backtisch für Rezepte, ein Regal mit gewonnenen
Verwandlungen zum Ausprobieren, Zugang zu den Prüfungen. Die Torte hat ein Teil pro Level und
eines vom Finale. In einem Bild der Backstube überlappten sich die Beschriftungen benachbarter
Türen, achte bei mehr Türen besonders darauf.
- Intro und Abspann passen zur neuen Anzahl. Vorhandene Spielstände laden weiterhin.

---

# Umsetzung

## Technik

- Sichere zuerst den aktuellen Stand: Prüfe mit `git status`, ob noch Änderungen offencommitte sie vor dem Umbau. Danach nach jedem Schritt ein lokaler Commit, nichts pushen.
- Jede Verwandlung ist ein eigener Baustein mit eigener Bewegung, eigenem Aussehen und eigenen
Werten in `tuning.gd`. `player.gd` soll nicht zu einer Sammlung von Sonderfällen werden.     - Auch die Werte für Schwierigkeit, Zuckerrausch und Rezepte stehen gesammelt an einer Stelle,  damit ich sie leicht ändern kann.
- Laufen, Springen, Wellen und Wellensprung fühlen sich ohne Verwandlung, Rezept und Rgenauso an wie jetzt.
- Baue die nötigen neuen Bodenformen (Hügel, Wände, Innenräume, Wasser), statt die IdeenInseln zu zwängen. Gegner sind bisher fest an eine Gelee-Insel gebunden und müssen aucfunktionieren. Wo Wellen den Boden bewegen, rechnen Shader und Spiellogik weiterhin dieselbe    Formel.
- Die Kamera bekommt für jede Verwandlung passendes Verhalten, besonders beim Tauchen,in Gängen und beim Zielen. Im Kampf hält sie die Angreifer möglichst im Bild.
- Modelle, Musik und Töne entstehen wie bisher selbst, ohne heruntergeladene Assets.
## Vorgehen
1. **Stand sichern** und die vorhandenen Tests laufen lassen.
2. **Spielplatz:** Baue alle sechs Verwandlungen spielbar in einfachen Testräumen, dazKampfarena mit klügeren Gegnern, Zuckerrausch, drei Rezepten und den drei Schwierigkeitsgraden. Noch ohne schöne Grafik, aber mit fertigem Bewegungsgefühl, Grundgeräuschen und Kamera, erreichbar über einen einzigen Startbefehl. **Halte hier an**, sag mir, wie ich alles ausprobiere, und warte auf mein Urteil. Ob etwas Spaß macht und wie schwer es ist, kann ich
besser beurteilen als ein Test.
3. **Ein Level komplett auf Endqualität:** Puddingbecken mit Taucherglocke, Gegnern, Arena,
Zwischenboss und Zutaten. Es ist der Maßstab für die übrigen.
4. **Die übrigen Level**, eines nach dem anderen, jeweils fertig mit Musik, Gegnern, Geheimnissen
und Tests.
5. **Finale, Backstube mit Rezepten, Meisterprüfungen, Kostüme.**
6. **Feinschliff:** alles durchspielen, die schwächsten fünf Stellen benennen und verbessern.
Führe `FORTSCHRITT.md` mit: was fertig ist, was offen ist, was als Nächstes kommt. So kann ich jederzeit unterbrechen. Wird es zu viel, streiche in dieser Reihenfolge und sag es mir: Kostüme,
Meisterprüfungen, einzelne Rezepte. Nicht streichen: die sechs Verwandlungen, den Grund zkämpfen und das Finale.

## Prüfen
- **Durchläufe:** Jede Verwandlung mit ihren wichtigsten Aktionen, jedes Level vom Start bis zum
Ziel ohne Teleportieren, alle Geheimnisse erreichbar, Rezepte und Rausch wirken, alte Spiladen.
- **Schwierigkeit:** Lass zwei automatische Spieler antreten. Einer greift stur an, ohne auszuweichen: Auf Normal muss er ab Level 2 in Arenen und gegen Bosse verlieren. Einer reagiert
auf Ankündigungen: Er muss auf jedem Grad gewinnen können. Vergleiche Treffer und Kampfdauer mit
dem jetzigen Stand.
- **Ansehen:** Beurteile Screenshots und Bildfolgen aus der echten Spielkamera kritisch, auch
volle Kämpfe auf Lesbarkeit. Lege von jedem Level ein Bild nebeneinander: Wirken zwei davon
austauschbar, überarbeite eines.
- **Leistung:** Stabile 60 FPS bei 1920×1080 auf der RTX 3060 Laptop, gemessen an der
aufwendigsten Stelle jedes Levels.
- Testläufe fangen den Mauszeiger nicht ein und beenden sich immer selbst.

## Fertig ist es, wenn

- man von Titelbild bis Abspann alle sechs Level und das Finale ohne Fehler durchspielen kann,
- man für jedes Level in einem Satz sagen kann, was man dort tut und sonst nirgends,
- man für jede Gegnerart sagen kann, wie man sie besiegt und was man davon hat,
- alle Tests bestehen und Godot keine Fehler oder Warnungen aus unserem Code meldet,
- `build/Wobble.exe` neu gebaut ist und startet,
- `README.md` den neuen Stand beschreibt.


---

# Nachtrag: Urteil zum Spielplatz (23.12.2026)

- Die neuen Fähigkeiten sind cool. Ob sie Spaß machen, hängt ganz davon ab, wie sie in den Leveln
  eingesetzt werden. Das Leveldesign muss durchdacht sein, sonst funktioniert es nicht.
- Andere Kameraperspektiven sind im ganzen Spiel erlaubt, wenn sie zur Stelle passen.
