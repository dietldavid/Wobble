shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Trichterwand: Limonade mit Vanille- und Erdbeerschlieren, die sich in den Abfluss dreht. Unten kommt Licht herauf.
// Alle Schichten drehen gleich schnell um die Achse, sonst zieht die Zeit das Muster zu immer feineren Linien.
uniform vec3 mitte;
uniform float hoch = 166.0; // Oberkante über der Mitte
uniform float lang = 176.0; // Höhe des Trichters
varying vec3 ort;

float korn(vec2 p, float rund) { // Rauschen, das in x nach rund Feldern nahtlos schließt
	vec2 i = floor(p);
	float x0 = floor(mod(i.x + 0.5, rund)); // + 0.5: genau auf dem Vielfachen rundet die Grafikkarte mal so, mal so, das gab eine Naht
	float x1 = floor(mod(i.x + 1.5, rund));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(vec2(x0, i.y), vec2(127.1, 311.7)), dot(vec2(x1, i.y), vec2(127.1, 311.7)), dot(vec2(x0, i.y + 1.0), vec2(127.1, 311.7)), dot(vec2(x1, i.y + 1.0), vec2(127.1, 311.7)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void vertex() {
	ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 d = ort - mitte;
	float tief = clamp((hoch - d.y) / lang, 0.0, 1.0);
	float a = atan(d.z, d.x) / TAU + 0.5;
	float w = a - TIME * 0.11 - tief * 2.6; // Spirale
	float grob = korn(vec2(w * 7.0, tief * 13.0), 7.0);
	float fein = korn(vec2(w * 22.0 + 3.0, tief * 44.0), 22.0);
	float haar = korn(vec2((w - TIME * 0.05) * 46.0, tief * 120.0 + fein * 1.5), 46.0);

	vec3 col = mix(vec3(0.015, 0.13, 0.34), vec3(0.01, 0.46, 0.6), smoothstep(0.0, 0.42, tief));
	col = mix(col, vec3(0.16, 0.95, 0.82), smoothstep(0.32, 0.72, tief));
	col *= 0.72 + 0.62 * grob; // Wülste
	col += vec3(0.1, 0.34, 0.36) * smoothstep(0.55, 0.9, fein) * (0.35 + tief);

	// aufgelöster Pudding zieht mit hinunter
	float zug = abs(fract(w * 2.0 + (grob - 0.5) * 0.5) - 0.5) * 2.0;
	float vanille = smoothstep(0.8, 0.93, zug + (fein - 0.5) * 0.16);
	float beere = smoothstep(0.86, 0.95, 1.0 - zug + (fein - 0.5) * 0.14);
	col = mix(col, vec3(1.0, 0.74, 0.34) * (0.5 + 0.6 * grob + 0.4 * tief), vanille * 0.86);
	col = mix(col, vec3(1.0, 0.3, 0.5) * (0.45 + 0.6 * grob + 0.4 * tief), beere * 0.8);

	// Schaumfäden und Glanz auf den Wülsten
	float schaum = smoothstep(0.7, 0.86, haar * 0.62 + fein * 0.5) * smoothstep(0.03, 0.2, tief);
	col = mix(col, vec3(0.9, 1.0, 0.97), schaum * 0.6);
	vec3 n = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, (grob - 0.5) * 1.6 + (fein - 0.5) * 0.7, 0.0, 0.0)).xyz);
	float kante = pow(1.0 - abs(dot(n, normalize(VIEW))), 3.0);
	col += vec3(0.3, 0.55, 0.75) * kante * 0.4;

	// Licht am Ende des Abflusses
	float glut = smoothstep(0.58, 1.0, tief);
	col = mix(col, vec3(1.0, 0.93, 0.66) * 1.5, glut * glut);
	ALBEDO = col;
}
