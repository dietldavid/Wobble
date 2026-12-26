// Gemeinsame Werte des Puddingbeckens. Gesetzt von scripts/becken/lichtwelt.gd, für alle Shader gleich.
// In alten Räumen steht wasser_hoehe auf -9999: Dann tut hier nichts etwas.
global uniform float wasser_hoehe; // Meeresspiegel in der Nähe der Kamera
global uniform float wasser_klar; // 1 = flüssig, 0 = fest
global uniform float wasser_zeit; // wie Waves.time, hält in der Pause an
global uniform vec3 sonne_richtung; // zeigt zur Sonne
global uniform vec4 puls_ort; // letzte Druckwelle: Mitte, Radius
global uniform vec4 puls_kraft; // Stärke, Breite der Front, frei, frei
global uniform vec3 klecks_ort; // Klecks' Mitte, Pflanzen weichen aus
global uniform vec4 abglanz : source_color; // Licht, das der helle Pudding von unten zurückwirft

// Tanzende Lichtlinien auf allem, was unter Wasser liegt. p = Ort, n = Normale (Welt).
vec3 kaustik(vec3 p, vec3 n) {
	float tief = wasser_hoehe - p.y;
	if (tief < 0.0 || wasser_klar < 0.01) { return vec3(0.0); }
	vec2 q = (p.xz + sonne_richtung.xz / max(sonne_richtung.y, 0.2) * tief) * 0.42;
	float t = wasser_zeit * 0.8;
	float net = abs(sin(q.x + sin(q.y * 1.3 + t)) * sin(q.y * 1.1 + sin(q.x * 0.9 - t * 0.8)));
	float licht = smoothstep(0.2, 0.0, net) * max(dot(n, sonne_richtung), 0.0);
	return vec3(1.0, 0.95, 0.72) * licht * smoothstep(0.0, 0.8, tief) * exp(-tief * 0.07) * wasser_klar;
}
