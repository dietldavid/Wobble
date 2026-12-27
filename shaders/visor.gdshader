shader_type spatial;
// LED-Gesicht. mood wie PlayerVisual.Mood: 0 ruhig, 1 fröhlich, 2 Sterne, 3 Schreck, 4 entschlossen, 5 schwindlig, 6 schläfrig

uniform vec3 eye_color : source_color = vec3(0.1, 1.0, 0.8);
uniform vec3 star_color : source_color = vec3(1.0, 0.7, 0.1);
uniform int mood = 0;
uniform vec2 look = vec2(0.0);
uniform float lid = 0.0;
uniform float open = 1.0; // Augen kneifen beim Wechsel der Laune
uniform float talk = 0.0; // Mund beim Reden

varying vec3 at;

float disc(vec2 p, vec2 r) {
	return smoothstep(1.06, 0.9, length(p / r));
}

float star(vec2 p, float r) {
	float a = atan(p.x, p.y);
	float seg = 6.2831853 / 5.0;
	a = abs(mod(a + seg * 0.5, seg) - seg * 0.5);
	vec2 q = length(p) * vec2(cos(a), sin(a));
	vec2 tip = vec2(r, 0.0);
	vec2 dent = r * 0.5 * vec2(cos(seg * 0.5), sin(seg * 0.5));
	vec2 n = normalize(vec2(tip.y - dent.y, dent.x - tip.x));
	float d = dot(q - tip, -n);
	return smoothstep(0.012, -0.012, d) ;
}

void vertex() {
	at = VERTEX; // Einheitskugel; -Z zeigt nach vorne (Knoten ist um 180 Grad gedreht)
}

void fragment() {
	vec2 p = vec2(-at.x, at.y) * vec2(0.37, 0.27) - look * vec2(0.05, 0.04);
	p.y -= 0.005;
	p.x = abs(p.x) - 0.135;
	p.y /= mix(0.12, 1.0, open);
	float eye = disc(p, vec2(0.05, 0.078));
	eye -= disc(p - vec2(0.012, 0.03), vec2(0.014, 0.018)) * 0.55; // Lichtpunkt, damit der Blick lebt
	vec3 tint = eye_color;
	if (mood == 1) {
		vec2 q = p + vec2(0.0, 0.025);
		eye = smoothstep(0.02, 0.012, abs(length(q) - 0.055)) * step(0.0, q.y);
	} else if (mood == 2) {
		eye = star(p, 0.098);
		tint = star_color;
	} else if (mood == 3) {
		eye = disc(p, vec2(0.075, 0.098)) - disc(p, vec2(0.03, 0.036));
	} else if (mood == 4) {
		eye = disc(p, vec2(0.06, 0.07)) * step(p.y, 0.02 + p.x * 0.5);
	} else if (mood == 5) {
		float line = min(abs(p.x + p.y), abs(p.x - p.y));
		eye = smoothstep(0.022, 0.014, line) * step(max(abs(p.x), abs(p.y)), 0.055);
	} else if (mood == 6) {
		vec2 q = p - vec2(0.0, 0.02);
		eye = smoothstep(0.018, 0.010, abs(length(q) - 0.05)) * step(q.y, -0.012);
	}
	if (lid > 0.5 && mood == 0) {
		eye = disc(p, vec2(0.055, 0.012));
	}
	// Mund nur bei Freude und Schreck
	vec2 m = vec2(-at.x, at.y) * vec2(0.37, 0.27) + vec2(0.0, 0.085);
	if (mood == 1 || mood == 2) {
		eye = max(eye, smoothstep(0.014, 0.008, abs(length(m - vec2(0.0, 0.02)) - 0.05)) * step(m.y, 0.0));
	} else if (mood == 3) {
		eye = max(eye, disc(m + vec2(0.0, 0.01), vec2(0.028, 0.026)));
	}
	if (talk > 0.01) { // beim Reden geht der Mund auf und zu
		eye = max(eye, disc(m + vec2(0.0, 0.004), vec2(0.03, 0.008 + 0.022 * talk)));
	}
	eye *= step(at.z, 0.0);
	float led = 0.8 + 0.2 * step(0.3, fract(at.y * 26.0));
	ALBEDO = vec3(0.012, 0.012, 0.03);
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.02;
	EMISSION = tint * eye * led * 2.2 + vec3(0.01, 0.015, 0.04);
}
