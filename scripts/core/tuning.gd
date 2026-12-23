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

# --- Schweben ---
const HOVER_TIME := 1.0
const HOVER_RISE := 0.35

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

# --- Leben und Neustart ---
const HEARTS := 3
const INVINCIBLE_TIME := 1.5
const FALL_PAUSE := 0.4 ## Zeit in der Schokolade, bevor Klecks zurückkommt
const SEA_Y := -5.0

# --- Kamera ---
const CAM_DISTANCE := 9.5
const CAM_FOV := 62.0
const CAM_PITCH := -0.42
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
