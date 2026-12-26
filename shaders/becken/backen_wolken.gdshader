shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Nur beim Backen: Rundumbild plastischer Zuckerwatte-Wolken. R Sonne am Tag, G tiefe Abendsonne,
// B Himmelslicht, A Deckung. Zuordnung wie wolken_uv() in himmel.gdshaderinc.
uniform vec4 tile = vec4(0.0, 0.0, 1.0, 1.0);
const vec3 DAY = vec3(-0.55, 0.68, -0.48);
const vec3 EVENING = vec3(0.0, 0.2, -0.98);

vec3 hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float billow(vec3 p) { // Zellen mit runden Kuppen
	float sum = 0.0;
	float amp = 0.6;
	for (int o = 0; o < 4; o++) {
		vec3 c = floor(p);
		float d = 9.0;
		for (int k = 0; k < 27; k++) {
			vec3 q = c + vec3(float(k % 3), float((k / 3) % 3), float(k / 9)) - 1.0;
			vec3 v = q + 0.1 + 0.8 * hash3(q) - p;
			d = min(d, dot(v, v));
		}
		sum += amp * (1.0 - sqrt(d));
		p = p * 2.13 + 11.7;
		amp *= 0.5;
	}
	return sum;
}

uniform int cell_count = 14;

// Abstand zu den Wolken einer Lage: Ballen auf flachem Boden, je Winkelzelle eine Gruppe
float cloud_gap(vec3 p, float layer) {
	float n = 9.0 + layer * 6.0;
	float a = atan(p.x, p.z) / TAU * n;
	float c = floor(a);
	float all = 9.0;
	for (int i = -1; i <= 1; i++) {
		float id = mod(c + float(i), n);
		vec3 h = hash3(vec3(id, layer * 7.0 + 1.0, 3.0));
		if (h.x < 0.1 + layer * 0.06) { continue; }
		float size = mix(0.55, 1.25, h.y) * (1.0 - layer * 0.24);
		float ang = (c + float(i) + 0.5 + (h.z - 0.5) * 0.5) / n * TAU;
		vec3 mid = vec3(sin(ang), 0.0, cos(ang)) * 6.0;
		mid.y = mix(0.75, 0.05, layer * 0.5) + (hash3(vec3(id, layer, 9.0)).x - 0.3) * (1.6 - layer * 0.7);
		float best = 9.0;
		vec3 side = vec3(cos(ang), 0.0, -sin(ang));
		for (int k = 0; k < 9; k++) {
			vec3 r = hash3(vec3(id * 3.1 + layer * 40.0, float(k) + 0.5, 6.0));
			float x = (float(k) - 4.0) / 4.0;
			float rad = size * mix(0.42, 0.78, r.x) * (1.0 - 0.4 * x * x);
			vec3 o = mid + side * x * size * 1.5 + vec3(sin(ang), 0.0, cos(ang)) * (r.y - 0.5) * size * 0.8;
			o.y += rad * 0.5 + r.z * size * 0.62 * (1.0 - x * x);
			float d = length((p - o) * vec3(1.0, 1.12, 1.0)) - rad;
			float k2 = 0.16 * size;
			float m = max(k2 - abs(best - d), 0.0) / k2;
			best = min(best, d) - m * m * k2 * 0.25;
		}
		best = max(best, mid.y - 0.06 * size - p.y); // flacher Boden je Wolke
		all = min(all, best);
	}
	return all;
}

float dens(vec3 p, float layer, bool fine) {
	float d = cloud_gap(p, layer);
	if (d > 0.4) { return 0.0; }
	float b = fine ? billow(p * (2.3 + layer * 0.7) + layer * 5.0) : 0.6;
	return clamp((-d + (b - 0.66) * 0.4) * 9.0, 0.0, 1.0);
}

float sunlight(vec3 p, vec3 l, float layer) {
	float s = 0.0;
	float t = 0.05;
	for (int i = 0; i < 6; i++) {
		s += dens(p + l * t, layer, i < 3) * t * 0.6;
		t *= 1.6;
	}
	return exp(-s * 5.0);
}

void fragment() {
	vec2 uv = tile.xy + UV * tile.zw;
	float up = 1.0 - uv.y;
	float y = up * up * 1.04 - 0.04;
	float a = uv.x * TAU;
	float flat_r = sqrt(max(1.0 - y * y, 0.0));
	vec3 d = vec3(sin(a) * flat_r, y, cos(a) * flat_r);
	vec3 light = vec3(0.0);
	float seen = 1.0;
	for (int l = 0; l < 3; l++) {
		float layer = float(l);
		float from = 4.6 / max(flat_r, 0.2);
		float len = 2.9 / max(flat_r, 0.2);
		float step_len = len / 72.0;
		for (int i = 0; i < 72; i++) {
			if (seen < 0.01) { break; }
			vec3 p = d * (from + (float(i) + 0.5) * step_len);
			float v = dens(p, layer, true);
			if (v > 0.01) {
				float take = seen * (1.0 - exp(-v * step_len * 26.0));
				float sky = 0.35 + 0.65 * clamp(1.0 - dens(p + vec3(0.0, 0.16, 0.0), layer, false) * 0.55 - dens(p + vec3(0.0, 0.4, 0.0), layer, false) * 0.35, 0.0, 1.0);
				light += take * vec3(sunlight(p, normalize(DAY), layer), sunlight(p, normalize(EVENING), layer), sky);
				seen -= take;
			}
		}
	}
	float cover = 1.0 - seen;
	COLOR = vec4(light / max(cover, 0.001), cover * smoothstep(-0.03, 0.015, y));
}
