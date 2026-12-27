shader_type canvas_item;
// Bossleiste: ein eingewickeltes Bonbon. Jeder Treffer beißt ein Stück ab, der Rest zieht hell nach.
uniform vec2 groesse = vec2(640.0, 60.0); // Bildpunkte
uniform float wert = 1.0;
uniform float rest = 1.0; // läuft dem Wert langsam nach
uniform float teile = 6.0;
uniform float blitz = 0.0;
uniform vec4 ton : source_color = vec4(1.0, 0.24, 0.5, 1.0);

const vec3 RAND = vec3(0.3, 0.03, 0.14);

float kasten(vec2 p, vec2 h, float r) {
	vec2 q = abs(p) - h + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

vec4 misch(vec4 u, vec3 f, float a) {
	float o = a + u.a * (1.0 - a);
	return vec4((f * a + u.rgb * u.a * (1.0 - a)) / max(o, 0.001), o);
}

void fragment() {
	vec2 p = (UV - 0.5) * groesse;
	float lang = groesse.x * 0.5 - 40.0;
	float d = kasten(p, vec2(lang, 17.0), 17.0);
	// gedrehte Enden des Papiers
	float x = abs(p.x) - lang + 5.0;
	float faecher = 4.0 + max(x, 0.0) * 0.52 + 1.6 * sin(p.y * 0.9);
	float ende = max(max(abs(p.y) - faecher, -x), x - 33.0 - 3.0 * cos(p.y * 0.7));
	vec4 c = vec4(0.0);
	c = misch(c, vec3(0.1, 0.0, 0.05), smoothstep(12.0, 0.0, min(d, ende) - 2.0) * 0.25);
	c = misch(c, RAND, 1.0 - smoothstep(3.5, 5.0, min(d, ende)));
	vec3 papier = mix(ton.rgb * 0.8, vec3(1.0, 0.86, 0.9), 0.5 + 0.5 * sin(p.y / max(faecher, 1.0) * 7.0));
	c = misch(c, papier, 1.0 - smoothstep(-0.7, 0.7, ende));
	c = misch(c, RAND, (1.0 - smoothstep(3.0, 4.5, d)));
	c = misch(c, vec3(0.42, 0.1, 0.25), 1.0 - smoothstep(-0.7, 0.7, d));
	float s = (p.x + lang) / (2.0 * lang);
	float innen = 1.0 - smoothstep(-0.7, 0.7, d + 2.0);
	c = misch(c, vec3(1.0, 0.95, 0.75), innen * (1.0 - smoothstep(-0.001, 0.001, s - rest)));
	float rund = 1.0 - pow(abs(p.y) / 17.0, 2.0);
	float streifen = smoothstep(-0.15, 0.15, sin((p.x + p.y * 0.9) * 0.19 - TIME * 0.7));
	vec3 f = mix(ton.rgb, mix(ton.rgb, vec3(1.0, 0.75, 0.84), 0.55), streifen) * (0.72 + 0.34 * rund);
	f = mix(f, vec3(1.0), smoothstep(2.4, 0.6, abs(p.y + 8.5)) * 0.65);
	c = misch(c, f, innen * (1.0 - smoothstep(-0.001, 0.001, s - wert)));
	float fuge = abs(fract(s * teile + 0.5) - 0.5) / teile * 2.0 * lang;
	c = misch(c, RAND, innen * (1.0 - smoothstep(1.2, 2.4, fuge)) * step(0.01, s) * step(s, 0.99) * 0.8);
	c = misch(c, vec3(1.0), (1.0 - smoothstep(-0.7, 0.7, min(d, ende))) * blitz * 0.8);
	COLOR *= c;
}
