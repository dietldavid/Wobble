shader_type canvas_item;
// Zuckersymbole der Anzeige, alle gerechnet: 0 Fruchtgummi-Herz, 1 Taler, 2 Konditorenmütze, 3 Glas mit Zuckerrausch.
uniform int art = 0;
uniform float voll = 1.0; // Herz/Mütze: 0 fehlt … 1 da; Glas: Füllstand
uniform vec4 ton : source_color = vec4(1.0, 0.16, 0.38, 1.0);
uniform float blitz = 0.0; // kurzes Aufleuchten
uniform float dreh = 0.0; // Taler: Drehwinkel

const vec3 RAND = vec3(0.3, 0.03, 0.14);
const vec2 LICHT = vec2(-0.5, 0.86);

float herz(vec2 p) {
	p = p * 0.68 + vec2(0.0, 0.57);
	p.x = abs(p.x);
	float d;
	if (p.y + p.x > 1.0) {
		d = length(p - vec2(0.25, 0.75)) - 0.35355;
	} else {
		vec2 a = p - vec2(0.0, 1.0);
		vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
		d = sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
	}
	return (d - 0.05) / 0.68;
}

float kasten(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float weich(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

float haube(vec2 p) {
	float d = weich(length(p - vec2(-0.4, 0.24)) - 0.31, length(p - vec2(0.4, 0.24)) - 0.31, 0.1);
	d = weich(d, length(p - vec2(0.0, 0.4)) - 0.38, 0.1);
	return weich(d, kasten(p - vec2(0.0, -0.1), vec2(0.43, 0.36), 0.08), 0.1);
}

float stern(vec2 p, float r) {
	const vec2 k1 = vec2(0.809016994, -0.587785252);
	const vec2 k2 = vec2(-0.809016994, -0.587785252);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = 0.48 * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

float form(vec2 p) {
	if (art == 0) { return herz(p); }
	if (art == 2) { return min(haube(p), kasten(p - vec2(0.0, -0.52), vec2(0.5, 0.17), 0.1)); }
	return length(p) - 0.78;
}

vec4 misch(vec4 u, vec3 f, float a) { // f mit Deckung a über u
	float o = a + u.a * (1.0 - a);
	return vec4((f * a + u.rgb * u.a * (1.0 - a)) / max(o, 0.001), o);
}

float korn(vec2 p) { return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5); }

void fragment() {
	vec2 p = (UV - 0.5) * 2.24;
	p.y = -p.y;
	float w = fwidth(p.y) * 0.75;
	vec4 c = vec4(0.0);
	if (art == 1) { p.x /= max(abs(cos(dreh)), 0.14); }
	if (art == 3) {
		float leib = kasten(p - vec2(0.0, -0.2), vec2(0.62, 0.66), 0.26);
		float deckel = kasten(p - vec2(0.0, 0.62), vec2(0.5, 0.17), 0.1);
		float ganz = min(leib, deckel);
		c = misch(c, ton.rgb, smoothstep(0.36, 0.0, ganz) * 0.55 * blitz);
		c = misch(c, vec3(0.1, 0.0, 0.05), smoothstep(0.2, 0.0, ganz + 0.02) * 0.25);
		c = misch(c, RAND, 1.0 - smoothstep(0.09 - w, 0.09 + w, ganz));
		c = misch(c, vec3(0.42, 0.12, 0.26), 1.0 - smoothstep(-w, w, leib));
		float pegel = mix(-0.86, 0.36, voll) + 0.035 * sin(p.x * 6.0 + TIME * 3.2) * smoothstep(0.0, 0.1, voll) * smoothstep(1.02, 0.95, voll);
		float drin = leib + 0.07;
		float honig = (1.0 - smoothstep(-w, w, drin)) * (1.0 - smoothstep(-w, w, p.y - pegel)) * step(0.004, voll);
		vec3 gold = mix(ton.rgb * vec3(0.95, 0.62, 0.35), ton.rgb * 1.1, smoothstep(-0.86, 0.36, p.y));
		for (int i = 0; i < 5; i++) { // Bläschen
			float f = float(i);
			float hoch = fract(TIME * (0.22 + 0.05 * f) + f * 0.37);
			vec2 b = vec2(sin(f * 2.4 + TIME) * 0.36, mix(-0.8, pegel, hoch));
			gold = mix(gold, vec3(1.0, 0.97, 0.8), 0.7 * (1.0 - smoothstep(-w, w, length(p - b) - 0.035 - 0.012 * f)));
		}
		gold = mix(gold, vec3(1.0, 0.95, 0.7), smoothstep(0.07, 0.0, abs(p.y - pegel)) * 0.8);
		c = misch(c, gold + blitz * 0.25, honig);
		c = misch(c, vec3(1.0), 0.75 * (1.0 - smoothstep(-w, w, kasten(p - vec2(-0.4, -0.12), vec2(0.05, 0.4), 0.05)))); // Glanz im Glas
		c = misch(c, vec3(1.0), 0.45 * (1.0 - smoothstep(-w, w, abs(leib + 0.035) - 0.02)));
		float karo = step(0.0, sin(p.x * 21.0)) * 0.5 + step(0.0, sin(p.y * 21.0)) * 0.5;
		c = misch(c, RAND, 1.0 - smoothstep(0.08 - w, 0.08 + w, deckel));
		c = misch(c, mix(vec3(1.0, 0.96, 0.92), vec3(0.95, 0.2, 0.36), karo) * (0.82 + 0.25 * smoothstep(0.45, 0.78, p.y)), 1.0 - smoothstep(-w, w, deckel));
		COLOR *= c;
	} else {
		float d = form(p);
		vec2 e = vec2(0.03, 0.0);
		vec2 g = normalize(vec2(form(p + e.xy) - d, form(p + e.yx) - d) + 0.0001);
		c = misch(c, vec3(0.1, 0.0, 0.05), smoothstep(0.24, 0.0, form(p + vec2(0.0, 0.06))) * 0.28);
		c = misch(c, RAND, 1.0 - smoothstep(0.1 - w, 0.1 + w, d));
		c = misch(c, vec3(0.44, 0.12, 0.27), 1.0 - smoothstep(-w, w, d)); // leere Mulde
		c = misch(c, vec3(0.3, 0.03, 0.14), smoothstep(-0.16, 0.0, d) * (1.0 - smoothstep(-w, w, d)) * max(dot(g, LICHT), 0.0) * 0.8);
		float klein = (1.0 - voll) * 0.62; // verschwindet nach innen
		float in_d = d + klein;
		float da = (1.0 - smoothstep(-w, w, in_d)) * step(0.02, voll);
		float tief = clamp(-in_d / 0.34, 0.0, 1.0);
		float hell = dot(g, LICHT) * (1.0 - tief);
		vec3 f;
		if (art == 0) { // Gummi: Licht fällt oben links hinein und leuchtet unten rechts heraus
			f = mix(ton.rgb * 0.72, ton.rgb, smoothstep(0.0, 0.7, tief));
			f += vec3(1.0, 0.45, 0.4) * max(-hell, 0.0) * 0.55 + vec3(1.0, 0.7, 0.75) * max(hell, 0.0) * 0.35;
			f = mix(f, vec3(1.0, 0.85, 0.9), step(0.93, korn(p * 17.0)) * 0.35);
			vec2 s = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * (p - vec2(-0.37, 0.4));
			f = mix(f, vec3(1.0), 0.92 * (1.0 - smoothstep(-0.02, 0.02, length(s / vec2(1.75, 1.0)) - 0.12)));
			f = mix(f, vec3(1.0), 0.75 * (1.0 - smoothstep(-0.02, 0.02, length(p - vec2(-0.6, 0.14)) - 0.05)));
		} else if (art == 1) {
			float r = length(p);
			f = mix(vec3(1.0, 0.56, 0.05), vec3(1.0, 0.86, 0.25), smoothstep(-0.7, 0.7, p.y));
			f = mix(f, vec3(0.86, 0.4, 0.02), smoothstep(0.05, 0.02, abs(r - 0.58)) * 0.8);
			f += max(dot(g, LICHT), 0.0) * smoothstep(0.58, 0.64, r) * 0.35;
			float st = stern(p, 0.42);
			f = mix(f, vec3(0.8, 0.36, 0.02), 1.0 - smoothstep(-0.02, 0.05, stern(p + vec2(-0.03, 0.05), 0.42)));
			f = mix(f, vec3(1.0, 0.95, 0.6), 1.0 - smoothstep(-w, w, st));
			f = mix(f, vec3(1.0), smoothstep(0.12, 0.0, abs(p.x + p.y * 0.5 - 2.6 * sin(dreh))) * 0.7);
		} else {
			f = mix(vec3(0.82, 0.74, 0.86), vec3(1.0, 0.98, 0.95), clamp(0.6 + 0.6 * hell + 0.3 * tief, 0.0, 1.0));
			f = mix(f, vec3(0.75, 0.62, 0.76), smoothstep(0.035, 0.0, abs(p.x - 0.17)) * step(p.y, 0.1) * 0.6);
			f = mix(f, vec3(0.75, 0.62, 0.76), smoothstep(0.035, 0.0, abs(p.x + 0.17)) * step(p.y, 0.1) * 0.6);
			float band = kasten(p - vec2(0.0, -0.52), vec2(0.5, 0.17), 0.1);
			f = mix(f, RAND, 0.5 * (1.0 - smoothstep(-w, w, band - 0.03)));
			f = mix(f, ton.rgb * (0.85 + 0.35 * smoothstep(-0.7, -0.35, p.y)), 1.0 - smoothstep(-w, w, band));
		}
		c = misch(c, f, da);
		c = misch(c, vec3(1.0), (1.0 - smoothstep(-w, w, d)) * blitz * 0.85);
		COLOR *= c;
	}
}
