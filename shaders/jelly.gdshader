shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Die Wellenformel MUSS identisch zu JellyIsland.height() in scripts/jelly_island.gd bleiben.
uniform vec4 waves[8]; // x, z, Startzeit, Amplitude
uniform float now = 0.0;
uniform vec4 dent = vec4(0.0); // x, z, Tiefe (nur Optik)
uniform vec3 color_top : source_color = vec3(1.0, 0.25, 0.45);
uniform vec3 color_deep : source_color = vec3(0.6, 0.02, 0.2);

varying vec3 wpos;
varying float lift;

float field(vec2 p) {
	float h = 0.05 * sin(p.x * 0.9 + now * 1.7) * sin(p.y * 0.8 + now * 1.3);
	for (int i = 0; i < 8; i++) {
		vec4 w = waves[i];
		float t = now - w.z;
		if (w.w <= 0.0 || t < 0.0 || t > 5.0) { continue; }
		float x = distance(p, w.xy) - t * 6.0;
		h += w.w * exp(-(x * x) / 2.56) * cos(x * 1.2) * smoothstep(0.0, 0.2, t) * exp(-t * 0.25);
	}
	return h;
}

float visual(vec2 p) {
	vec2 d = p - dent.xy;
	return field(p) - dent.z * exp(-dot(d, d) * 1.6);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = COLOR.r;
	float h = visual(w.xz);
	float e = 0.08;
	float dx = (visual(w.xz + vec2(e, 0.0)) - h) / e;
	float dz = (visual(w.xz + vec2(0.0, e)) - h) / e;
	NORMAL = normalize(NORMAL - vec3(dx, 0.0, dz) * max(NORMAL.y, 0.0) * k);
	VERTEX.y += h * k;
	lift = h * k;
	wpos = w + vec3(0.0, h * k, 0.0);
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float bubbles(vec3 p) {
	vec3 c = floor(p);
	vec3 f = fract(p) - 0.5;
	float r = hash(c);
	vec3 o = (vec3(hash(c + 3.1), hash(c + 7.7), hash(c + 5.3)) - 0.5) * 0.4;
	float d = length(f - o);
	float s = 0.08 + 0.17 * r;
	return step(0.6, r) * (smoothstep(s, s - 0.03, d) * 0.35 + smoothstep(0.05, 0.0, abs(d - s)) * 0.65);
}

void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 ray = refract(-wv, wn, 0.75);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);

	// Luftblasen in mehreren Tiefen: wirkt, als könnte man ins Gelee hineinsehen.
	float b = 0.0;
	for (int i = 1; i <= 4; i++) {
		float depth = float(i) * 0.45;
		b += bubbles((wpos + ray * depth - vec3(0.0, now * 0.12, 0.0)) * 1.3) / float(i + 1);
	}

	// Zuckerkristalle, funkeln je nach Blickwinkel; blenden in der Ferne aus.
	vec3 sc = floor(wpos * 26.0);
	float sp = pow(hash(sc + floor(wv * 9.0)), 60.0) * smoothstep(26.0, 8.0, length(VERTEX));

	vec3 col = mix(color_deep, color_top, clamp(0.62 + lift * 0.45 + wn.y * 0.2, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	CLEARCOAT = 0.8;
	CLEARCOAT_ROUGHNESS = 0.05;
	SSS_STRENGTH = 0.5;
	BACKLIGHT = color_top * 0.35;
	EMISSION = color_top * (0.06 + fres * 0.35 + b * 0.3 + max(lift, 0.0) * 0.15) + vec3(1.0, 0.95, 0.9) * sp * 1.5;
}
