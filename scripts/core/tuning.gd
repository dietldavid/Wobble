class_name Tuning
## Alle Spielwerte an einer Stelle. Einheiten: Meter, Sekunden, Meter pro Sekunde.

# --- Laufen ---
const RUN_SPEED := 8.0
const GROUND_ACCEL := 70.0
const TURN_ACCEL := 115.0 ## Beschleunigung, wenn man die Richtung umkehrt
const AIR_ACCEL := 36.0

# --- Springen ---
const JUMP_HEIGHT := 1.9 ## bei gehaltener Taste, ohne Schweben
const GRAVITY := 26.0
const CUT_GRAVITY := 2.4 ## Faktor, wenn die Taste früh losgelassen wird
const FALL_GRAVITY := 1.25
const HANG_SPEED := 2.0 ## unterhalb dieses Tempos wirkt am Scheitel weniger Schwerkraft
const HANG_GRAVITY := 0.6
const MAX_FALL := 26.0
const COYOTE_TIME := 0.13
const JUMP_BUFFER := 0.15
const LEDGE_HELP := 0.55 ## so knapp darunter wird man noch auf die Kante gehoben

# --- Düsenrucksack ---
const HOVER_TIME := 1.0 ## Sekunden Schub im Tank
const HOVER_RISE := 0.35 ## Steigen mit leerem Tank, und nach einem Wellensprung durchgehend
const JET_RISE := 4.4 ## Steigen mit vollem Tank: aus dem Stand gut 4 m Höhe
const JET_START := 1.6 ## ab diesem Steigtempo zündet der Schub

# --- Düsenstoß ---
const DASH_SPEED := 14.0
const DASH_TIME := 0.34
const DASH_WAIT := 0.45 ## Pause danach
const DASH_FUEL := 0.45 ## Anteil des Tanks in der Luft
const DASH_REACH := 1.7 ## so weit fegt der Schneebesen dabei Gegner weg
const DASH_JUMP_FUEL := 0.5 ## Tank nach einem Absprung aus dem Stoß

# --- Stampfen ---
const STOMP_HOP := 7.5
const STOMP_AIR_HOP := 4.0
const STOMP_WINDUP_GRAVITY := 32.0
const STOMP_SPEED := 32.0
const STOMP_STEER := 0.35
const STOMP_AMP := 1.2 ## Wellenhöhe beim Stampfen vom Boden
const STOMP_AMP_PER_METER := 0.13 ## Zuschlag je Meter Fallhöhe
const STOMP_AMP_MAX := 2.2

# --- Wellen ---
const WAVE_SPEED := 6.5
const WAVE_WIDTH := 1.6
const WAVE_DECAY := 0.15
const WAVE_LIFE := 5.0
const WAVE_RISE_TIME := 0.2

# --- Surfen und Wellensprung ---
const RIDE_MIN_AMP := 0.35 ## flachere Wellen tragen nicht mehr
const RIDE_MIN_RADIUS := 1.6 ## direkt am Einschlag zählt die Welle noch nicht
const RIDE_WINDOW := 1.25 ## so nah am Kamm gilt man als „auf der Welle“
const RIDE_PULL := 6.0 ## wie stark man sanft auf den Kamm gezogen wird
const RIDE_MEMORY := 0.18 ## so lange zählt der Kamm nach dem Verlassen noch
const RIDE_LEAD := 0.12 ## so viel zu früh darf man beim Aufholen drücken
const CHASE_SPEED := 10.8 ## Rückenwind beim Verfolgen einer Welle
const CHASE_RANGE := 9.0
const WAVE_JUMP_BASE := 3.0 ## Sprunghöhe = BASE + PER_AMP * Wellenhöhe
const WAVE_JUMP_PER_AMP := 2.2
const WAVE_JUMP_STILL := 0.6 ## Anteil, wenn man nicht mitläuft
const WAVE_JUMP_SPEED := 10.0 ## Tempo in der Luft nach einem Wellensprung

# --- Schneebesen-Wirbel ---
const WHIRL_TIME := 0.42
const WHIRL_COOLDOWN := 0.12
const WHIRL_RADIUS := 2.1
const WHIRL_MAGNET := 6.5
const WHIRL_LONG := 1.3 ## Taste halten: so lange kreiselt er weiter
const WHIRL_LONG_RADIUS := 2.8
const WHIRL_LONG_SPEED := 0.85 ## Lauftempo dabei

# --- Leben und Neustart ---
const HEARTS := 3
const INVINCIBLE_TIME := 1.5
const FALL_PAUSE := 0.4 ## Zeit in der Schokolade, bevor Klecks zurückkommt
const SEA_Y := -5.0

# --- Kamera ---
const CAM_DISTANCE := 8.0
const CAM_FOV := 54.0
const CAM_BLEND := 0.9 ## Sekunden für den Wechsel zwischen zwei Ansichten
const CAM_PITCH := -0.24
const CAM_MOUSE := 0.0032
const CAM_STICK := 3.0

# --- Materialien ---
const CHOCO_SPEED := 0.55 ## Schokolade bremst
const CARAMEL_SPEED := 0.4 ## Karamell klebt
const CARAMEL_JUMP := 0.55
const CRUMBLE_TIME := 0.9 ## so lange hält ein brüchiger Keks
const CRUMBLE_BACK := 3.0

# --- Rutsche ---
const SLIDE_SPEED := 17.0
const SLIDE_STEER := 9.0

# --- Bonbonkugel ---
const BALL_RADIUS := 1.25
const BALL_RADIUS_MAX := 2.1
const BALL_GROW := 0.085 ## Zuwachs je Streuselhaufen
const BALL_ACCEL := 15.0
const BALL_AIR_ACCEL := 9.0
const BALL_SPEED := 14.0 ## so schnell wird man aus eigener Kraft
const BALL_MAX := 34.0
const BALL_DRAG := 0.22
const BALL_BRAKE := 1.5 ## Abbremsen ohne Eingabe
const BALL_GRAVITY := 24.0
const BALL_JUMP := 9.5
const BALL_BOOST := 9.0 ## Schwungstoß mit dem Schneebesen
const BALL_BOOST_WAIT := 0.9
const BALL_SLAM := 36.0
const BALL_SLAM_KEEP := 0.95 ## Anteil der Fallenergie, den ein Aufprall am Hang in Tempo verwandelt
const BALL_WAVE_PUSH := 16.0
const BALL_WAVE_SPEED := 22.0
const BALL_WAVE_JUMP := 14.5
const BALL_BOUNCE := 0.45

# --- Taucherglocke ---
const DIVE_SPEED := 6.5
const DIVE_ACCEL := 16.0
const DIVE_RISE := 5.5
const DIVE_DASH := 14.0
const DIVE_DASH_TIME := 0.32
const DIVE_DASH_WAIT := 0.75
const DIVE_LEAP := 13.0 ## Sprung aus dem Wasser
const DIVE_RIDE_LEAP := 19.5 ## Sprung aus dem Wasser vom Ritt auf der Druckwelle
const PULSE_SPEED := 11.0
const PULSE_RANGE := 17.0
const PULSE_WAIT := 0.7
const PULSE_RIDE_FROM := 0.12 ## in diesem Fenster nach dem Stoß trägt die Druckwelle den Schub
const PULSE_RIDE_TO := 0.6
const PULSE_RIDE_SPEED := 21.0
const BUBBLE_RISE := 4.2
const BUBBLE_POP := 9.0

# --- Karamell-Lasso ---
const ROPE_RANGE := 17.0
const ROPE_GRAVITY := 21.0
const ROPE_PUMP := 9.5
const ROPE_MIN := 3.5
const ROPE_MAX := 9.0
const ROPE_REEL := 5.0
const ROPE_RELEASE := 1.12
const ROPE_LIFT := 4.0 ## Zuschlag nach oben beim Loslassen
const ROPE_WAVE_SPEED := 17.0
const ROPE_GOLD_TIME := 0.24
const ROPE_GOLD := 1.45
const ROPE_GOLD_LIFT := 8.5
const ROPE_ZIP := 24.0
const WALL_RUN := 9.0
const WALL_TIME := 1.15
const WALL_JUMP := Vector2(8.5, 11.5) ## weg von der Wand, nach oben
const FLAIL_RADIUS := 2.7
const FLAIL_SPEED := 11.0
const THROW_SPEED := 26.0

# --- Windbeutel ---
const PUFF_FILL_TIME := 0.75
const PUFF_AIR := 3.0 ## Sekunden Steigen, bis man wieder festen Boden oder Aufwind braucht
const PUFF_RISE := 5.2
const PUFF_SINK := 2.3
const PUFF_SPEED := 7.0
const PUFF_ACCEL := 14.0
const JET_SPEED := Vector2(11.0, 25.0) ## leer bis voll
const JET_TIME := Vector2(0.25, 0.85)
const JET_STEER := 2.6
const DRAFT_RISE := 11.0
const GUST_SPEED := 9.0
const GUST_RANGE := 20.0
const GUST_LIFT := 13.0

# --- Knisterlampe ---
const LAMP_RANGE := 11.0
const LAMP_ANGLE := 34.0 ## halber Öffnungswinkel, in dem lichtscheue Gegner fliehen
const LAMP_FLASH := 0.5
const ECHO_SPEED := 13.0
const ECHO_RANGE := 34.0
const ECHO_GLOW := 5.0 ## so lange leuchtet Getroffenes nach
const FUSE_SPEED := 9.5
const CART_SPEED := 13.0

# --- Spritzbeutel ---
const AIM_SPEED := 0.55
const AIM_FOV := 46.0
const AIM_HELP := 5.0 ## Grad, in denen der Schuss sanft zum Ziel zieht
const AIM_SLOW := 0.5 ## Stick wird über einem Ziel langsamer
const CREAM_RATE := 0.19
const CREAM_SPEED := 38.0
const CREAM_DROP := 7.0
const CREAM_HITS := 3
const CREAM_STATUE_TIME := 8.0
const CREAM_BUILD_TIME := 20.0
const ICE_GRIP := 0.1

# --- Das Meer kippt ---
const TIP_HOLD := 0.42 ## so lange Stampfen halten, bis Loslassen kippt (echte Sekunden)
const TIP_AIM := 0.18 ## so lange muss man davon sichtbar zielen
const TIP_SLOW := 0.2 ## Zeitlupe beim Zielen
const TIP_SLOW_TIME := 2.6 ## danach läuft die Zeit langsam wieder an
const TIP_FRONT := 90.0 ## so schnell läuft die Farbgrenze über das Meer
const SWELL_HEIGHT := 3.4 ## Woge einer Druckwelle direkt an der Oberfläche
const SWELL_DEPTH := 8.0 ## ab dieser Tiefe entsteht keine Woge mehr
const SWELL_SPEED := 5.0
const SWELL_WIDTH := 2.4
const SWELL_LIFE := 7.0
const CORK_SPEED := 28.0 ## die Glocke schießt nach oben, wenn der Pudding fest wird
const CORK_HOP := 7.5
