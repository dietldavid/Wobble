// Gemeinsame Werte des Puddingbeckens. Gesetzt von scripts/becken/lichtwelt.gd, für alle Shader gleich.
// In alten Räumen steht wasser_hoehe auf -9999: Dann tut hier nichts etwas.
global uniform float wasser_hoehe; // Meeresspiegel in der Nähe der Kamera
global uniform float wasser_klar; // 1 = flüssig, 0 = fest
global uniform float wasser_zeit; // wie Waves.time, hält in der Pause an
global uniform vec3 sonne_richtung; // zeigt zur Sonne
global uniform vec4 puls_ort; // letzte Druckwelle: Mitte, Radius
global uniform vec4 puls_kraft; // Stärke, Breite der Front, frei, Stärke der Kaustik
global uniform vec3 klecks_ort; // Klecks' Mitte, Pflanzen weichen aus
global uniform vec4 abglanz : source_color; // Licht, das der helle Pudding von unten zurückwirft

float kaustik_netz(vec2 q, float t) { // Brennlinien einer welligen Oberfläche
	vec2 p = mod(q * TAU, TAU) - 250.0;
	vec2 i = p;
	float c = 1.0;
	for (int n = 0; n < 3; n++) {
		float s = t * (1.0 - 3.5 / float(n + 1));
		i = p + vec2(cos(s - i.x) + sin(s + i.y), sin(s - i.y) + cos(s + i.x));
		c += 1.0 / length(vec2(p.x / (sin(i.x + s) * 200.0), p.y / (cos(i.y + s) * 200.0)));
	}
	return pow(abs(1.17 - pow(c / 3.0, 1.4)), 8.0);
}

// Tanzende Lichtlinien auf allem, was unter Wasser liegt. p = Ort, n = Normale (Welt).
vec3 kaustik(vec3 p, vec3 n) {
	float tief = wasser_hoehe - p.y;
	float hell = max(dot(n, sonne_richtung), 0.0) * wasser_klar;
	if (tief < 0.0 || hell < 0.01) { return vec3(0.0); }
	vec2 q = p.xz + sonne_richtung.xz / max(sonne_richtung.y, 0.35) * tief;
	float t = wasser_zeit * 0.55;
	// zwei gedrehte Lagen: Hell wird es nur, wo sich ihre Linien treffen, darum wiederholt sich nichts
	float a = kaustik_netz(q / 9.7, t + 23.0);
	float b = kaustik_netz(vec2(0.8 * q.x + 0.6 * q.y, 0.8 * q.y - 0.6 * q.x) / 6.3, t * 1.17);
	float licht = min(min(a, b) * 2.2 + a * b * 1.2, 1.6);
	return vec3(1.0, 0.95, 0.72) * licht * hell * smoothstep(0.0, 0.8, tief) * exp(-tief * 0.028) * puls_kraft.w;
}
