shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Nur beim Backen (scripts/becken/licht_backen.gd): kachelbare Texturen für Meer, Wolkenmeer und Porzellan.
uniform vec4 tile = vec4(0.0, 0.0, 1.0, 1.0);
uniform int kind = 0; // 0 Sahne, 1 Haut, 2 Wellen, 3 Watte, 4 Zwiebelmuster

vec4 hash4(vec2 p) {
	vec4 q = fract(vec4(p.xyx, p.y) * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	q += dot(q, q.wzxy + 33.33);
	return fract((q.xxyz + q.yzzw) * q.zywx);
}

// Gradientenrauschen mit Periode n, etwa -1..1
float gn(vec2 p, vec2 n) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float v[4];
	for (int k = 0; k < 4; k++) {
		vec2 o = vec2(float(k & 1), float(k >> 1));
		float a = hash4(mod(i + o, n) + 7.7).x * TAU;
		v[k] = dot(vec2(cos(a), sin(a)), f - o);
	}
	return mix(mix(v[0], v[1], u.x), mix(v[2], v[3], u.x), u.y) * 1.5;
}

float fbm(vec2 p, float n) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 6; i++) {
		s += a * gn(p * n + float(i) * 3.1, vec2(n));
		n *= 2.0;
		a *= 0.5;
	}
	return s;
}

float stream(vec2 p) {
	return gn(p * 3.0, vec2(3.0)) + 0.42 * gn(p * 7.0 + 2.3, vec2(7.0)) + 0.14 * gn(p * 15.0 + 5.1, vec2(15.0));
}

// Läuft rückwärts durch eine wirbelnde Strömung: So verziehen sich Tropfen zu Schlieren.
vec2 stirred(vec2 p, float time) {
	const int N = 48;
	float e = 0.002;
	for (int i = 0; i < N; i++) {
		vec2 v = vec2(stream(p + vec2(0.0, e)) - stream(p - vec2(0.0, e)), stream(p - vec2(e, 0.0)) - stream(p + vec2(e, 0.0))) / (2.0 * e);
		p += v * time / float(N);
	}
	return p;
}

// Tropfen mit Ringen, je Zelle höchstens einer
float drops(vec2 p, float n, float chance, float rings, float salt) {
	vec2 q = p * n;
	vec2 c = floor(q);
	float best = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = c + vec2(float(x), float(y));
			vec4 h = hash4(mod(o, n) + salt);
			if (h.w > chance) { continue; }
			float r = mix(0.35, 0.85, h.z);
			float d = length(q - o - 0.2 - 0.6 * h.xy) / r;
			if (d < 1.0) { best = max(best, smoothstep(1.0, 0.0, d) * mix(1.0, 0.5 + 0.5 * cos(d * rings * TAU), step(0.5, rings)) + 0.25 * (1.0 - d)); }
		}
	}
	return clamp(best, 0.0, 1.0);
}

vec2 worley(vec2 p, float n, float salt) { // F1, F2
	vec2 q = p * n;
	vec2 c = floor(q);
	vec2 f = vec2(9.0);
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 o = c + vec2(float(x), float(y));
			float d = length(q - o - 0.1 - 0.8 * hash4(mod(o, n) + salt).xy);
			if (d < f.x) { f = vec2(d, f.x); } else if (d < f.y) { f.y = d; }
		}
	}
	return f;
}

vec4 cream(vec2 p) {
	vec2 q = stirred(p, 0.05);
	float ribbon = drops(q, 4.0, 0.62, 2.4, 1.0);
	float strands = pow(0.5 + 0.5 * sin(TAU * (q.x * 7.0 + q.y * 16.0) + gn(q * 5.0, vec2(5.0)) * 3.0), 3.0) * smoothstep(-0.1, 0.5, gn(q * 4.0 + 1.7, vec2(4.0)));
	float pool = 0.5 + 0.5 * (gn(p * 6.0 + 3.0, vec2(6.0)) + 0.3 * gn(p * 13.0, vec2(13.0)));
	return vec4(ribbon, pool, 0.5 + 0.5 * fbm(p, 3.0), strands);
}

float skin_height(vec2 p) {
	vec2 q = stirred(p, 0.022);
	vec2 w = q + 0.02 * vec2(gn(q * 9.0, vec2(9.0)), gn(q * 9.0 + 4.0, vec2(9.0)));
	float a = 1.0 - abs(gn(vec2(w.x * 9.0, w.y * 34.0), vec2(9.0, 34.0)));
	float b = 1.0 - abs(gn(vec2(w.x * 38.0, w.y * 14.0) + 3.0, vec2(38.0, 14.0)));
	float c = 1.0 - abs(gn(vec2(w.x * 31.0, w.y * 83.0) + 9.0, vec2(31.0, 83.0)));
	float where = smoothstep(-0.35, 0.45, gn(q * 5.0 + 8.0, vec2(5.0)));
	return mix(b * b, a * a, where) * 0.75 + c * c * 0.2 + 0.25 * gn(q * 6.0, vec2(6.0));
}

vec4 skin(vec2 p) {
	float e = 1.0 / 1024.0;
	float h = skin_height(p);
	vec2 s = vec2(skin_height(p + vec2(e, 0.0)) - h, skin_height(p + vec2(0.0, e)) - h) * 9.0;
	vec2 f = worley(p, 46.0, 3.0);
	float r = 0.12 + 0.24 * hash4(floor(p * 23.0)).x;
	float bubble = smoothstep(r, r - 0.07, f.x) * (0.45 + 0.55 * smoothstep(r - 0.16, r - 0.03, f.x));
	return vec4(clamp(s * 0.5 + 0.5, 0.0, 1.0), clamp(h, 0.0, 1.0), bubble);
}

vec4 ripples(vec2 p) {
	vec2 s = vec2(0.0);
	for (int i = 0; i < 72; i++) {
		vec4 h = hash4(vec2(float(i) * 1.7, 4.2));
		float k = mix(2.0, 26.0, pow(float(i) / 72.0, 1.5));
		float a = (h.x - 0.5) * 2.6 + 0.5;
		vec2 n = floor(vec2(cos(a), sin(a)) * k + 0.5);
		s += n * cos(TAU * (dot(n, p) + h.y)) / max(dot(n, n), 1.0);
	}
	vec2 w = p + 0.012 * vec2(gn(p * 11.0, vec2(11.0)), gn(p * 11.0 + 5.0, vec2(11.0)));
	vec2 big = worley(w, 13.0, 5.0);
	vec2 small = worley(w, 41.0, 8.0);
	float lace = smoothstep(0.24, 0.02, big.y - big.x) * 0.75 + smoothstep(0.2, 0.0, small.y - small.x) * 0.45;
	float ray = 1.0 - abs(gn(p * 8.0, vec2(8.0)) + 0.5 * gn(p * 17.0 + 2.0, vec2(17.0)));
	return vec4(clamp(s * 0.16 + 0.5, 0.0, 1.0), clamp(lace, 0.0, 1.0), pow(clamp(ray, 0.0, 1.0), 5.0));
}

vec4 cotton(vec2 p) {
	float h = 0.0;
	float amp = 1.0;
	float n = 5.0;
	float sum = 0.0;
	for (int o = 0; o < 5; o++) {
		vec2 q = p * n + 0.18 * vec2(gn(p * n, vec2(n)), gn(p * n + 7.0, vec2(n)));
		vec2 c = floor(q);
		float best = 0.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 k = c + vec2(float(x), float(y));
				vec4 r = hash4(mod(k, n) + float(o) * 11.0);
				float d = length(q - k - 0.15 - 0.7 * r.xy) / mix(0.6, 1.0, r.z);
				best = max(best, sqrt(max(1.0 - d * d, 0.0)) * mix(0.55, 1.0, r.w));
			}
		}
		h += best * amp;
		sum += amp;
		amp *= 0.46;
		n *= 2.0;
	}
	return vec4(h / sum, 0.5 + 0.5 * fbm(p, 8.0), 0.0, 1.0);
}

// --- Zwiebelmuster, p in 0..2 x 0..1, kachelt in x ---
float leaf(vec2 p, vec2 a, float ang, float len, float wide) {
	p -= a;
	p = vec2(cos(ang) * p.x + sin(ang) * p.y, -sin(ang) * p.x + cos(ang) * p.y);
	float k = clamp(p.x / len, 0.0, 1.0);
	return max(abs(p.y) - wide * sin(PI * pow(k, 0.7)) , max(-p.x, p.x - len));
}

vec2 blossom(vec2 p, float r, float n) { // Linie, Fläche
	float a = atan(p.y, p.x);
	float d = length(p);
	float line = 1.0;
	float wash = d - r * (0.84 + 0.16 * abs(cos(a * n * 0.5)));
	for (int i = 0; i < 4; i++) {
		float k = 1.0 - float(i) * 0.25;
		float edge = r * k * (0.84 + 0.16 * abs(cos(a * n * 0.5 + float(i) * PI * 0.5)));
		line = min(line, abs(d - edge) - 0.0035);
	}
	line = min(line, d - r * 0.1);
	return vec2(line, wash);
}

vec4 onion(vec2 p) {
	float line = 1.0;
	float wash = 1.0;
	for (int k = -1; k <= 1; k++) {
		vec2 q = p - vec2(float(k) * 2.0, 0.0);
		// Ranke
		float y = 0.5 + 0.17 * sin(q.x * PI * 2.0);
		float slope = 0.17 * PI * 2.0 * cos(q.x * PI * 2.0);
		line = min(line, abs(q.y - y) / sqrt(1.0 + slope * slope) - 0.006);
		// Blätter an der Ranke
		for (int i = 0; i < 16; i++) {
			float x = (float(i) + 0.5) / 8.0;
			vec2 at = vec2(x, 0.5 + 0.17 * sin(x * PI * 2.0));
			float dir = atan(0.17 * PI * 2.0 * cos(x * PI * 2.0), 1.0);
			float side = (i & 1) == 0 ? 0.85 : -0.85;
			float d = leaf(q, at, dir + side, 0.12 + 0.03 * float(i % 3), 0.024);
			wash = min(wash, d);
			line = min(line, abs(d) - 0.0032);
			line = min(line, max(leaf(q, at, dir + side, 0.11, 0.003), -1.0));
		}
		// Pfingstrosen und Zwiebeln
		for (int i = 0; i < 2; i++) {
			vec2 b = blossom(q - vec2(0.25 + float(i), 0.3), 0.135, 9.0);
			float hide = b.y;
			line = max(line, -hide);
			wash = max(wash, -hide);
			line = min(line, max(b.x, b.y - 0.004));
			wash = min(wash, max(b.y, -(length(q - vec2(0.25 + float(i), 0.3)) - 0.06)));
			vec2 z = q - vec2(0.75 + float(i), 0.72);
			float bulb = length(z * vec2(1.0, 1.15)) - 0.105 * (1.0 + 0.55 * smoothstep(0.03, -0.14, z.y) * (1.0 - smoothstep(0.0, 0.06, abs(z.x))));
			line = max(line, -bulb);
			wash = max(wash, -bulb);
			line = min(line, abs(bulb) - 0.006);
			line = min(line, max(abs(abs(z.x) - 0.045 * cos(z.y * 11.0)) - 0.0035, bulb));
			line = min(line, max(abs(z.x) - 0.003, bulb));
			wash = min(wash, max(bulb, abs(z.x) - 0.045 * cos(z.y * 11.0)));
			for (int c = -1; c <= 1; c++) {
				float d = leaf(z, vec2(0.0, -0.13), -PI * 0.5 + float(c) * 0.6, 0.075, 0.016);
				wash = min(wash, d);
				line = min(line, abs(d) - 0.003);
			}
			// Streublümchen
			vec2 s = q - vec2(0.02 + float(i), 0.86);
			vec2 t = blossom(s, 0.045, 5.0);
			line = min(line, t.x);
			wash = min(wash, t.y);
			s = q - vec2(0.52 + float(i), 0.14);
			t = blossom(s, 0.045, 5.0);
			line = min(line, t.x);
			wash = min(wash, t.y);
		}
	}
	// Borten
	line = min(line, abs(p.y - 0.03) - 0.007);
	line = min(line, abs(p.y - 0.97) - 0.007);
	vec2 d = vec2(fract(p.x * 14.0) / 14.0 - 0.5 / 14.0, abs(p.y - 0.5) - 0.44);
	line = min(line, length(d) - 0.011);
	return vec4(clamp(0.5 - line * 14.0, 0.0, 1.0), clamp(0.5 - wash * 14.0, 0.0, 1.0), 0.0, 1.0);
}

void fragment() {
	vec2 p = tile.xy + UV * tile.zw;
	switch (kind) {
		case 0: COLOR = cream(p); break;
		case 1: COLOR = skin(p); break;
		case 2: COLOR = ripples(p); break;
		case 3: COLOR = cotton(p); break;
		default: COLOR = onion(p * vec2(2.0, 1.0)); break;
	}
}
