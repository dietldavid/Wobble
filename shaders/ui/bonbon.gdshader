shader_type canvas_item;
// Bossleiste: flacher Balken aus einem Stück je Treffer. Der Verlust zieht hell nach.
uniform vec2 groesse = vec2(640.0, 60.0); // Bildpunkte
uniform float wert = 1.0;
uniform float rest = 1.0; // läuft dem Wert langsam nach
uniform float teile = 6.0;
uniform float blitz = 0.0;
uniform vec4 ton : source_color = vec4(1.0, 0.33, 0.5, 1.0);

float kasten(vec2 p, vec2 h, float r) {
	vec2 q = abs(p) - h + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * groesse;
	float lang = groesse.x * 0.5 - 24.0;
	float d = kasten(p, vec2(lang, 9.0), 9.0);
	float s = (p.x + lang) / (2.0 * lang);
	float stueck = 2.0 * lang / teile;
	float fuge = smoothstep(1.2, 2.2, abs(fract(s * teile + 0.5) - 0.5) * stueck); // Lücken zwischen den Stücken
	fuge = max(fuge, max(step(s, 0.4 / teile), step(1.0 - 0.4 / teile, s)));
	vec3 col = vec3(0.12, 0.07, 0.17);
	float a = 0.55;
	float heller = 1.0 - smoothstep(-0.001, 0.001, s - rest);
	float voll = 1.0 - smoothstep(-0.001, 0.001, s - wert);
	col = mix(col, vec3(1.0, 0.96, 0.85), heller);
	col = mix(col, ton.rgb * mix(0.9, 1.08, smoothstep(9.0, -9.0, p.y)), voll);
	col = mix(col, vec3(1.0), blitz * 0.8);
	a = mix(a, 1.0, max(heller, voll)) * (1.0 - smoothstep(-0.7, 0.7, d)) * fuge;
	float schatten = smoothstep(9.0, -2.0, kasten(p - vec2(0.0, 2.0), vec2(lang, 9.0), 9.0)) * 0.28;
	COLOR *= vec4(mix(vec3(0.08, 0.02, 0.12), col, a), max(a, schatten));
}
