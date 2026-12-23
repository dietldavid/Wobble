shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

#include "wave.gdshaderinc"

uniform float base_y = 0.0; // Ruhehöhe der Insel
uniform vec4 dent = vec4(0.0); // x, z, Tiefe (nur Optik)
uniform vec3 color_top : source_color = vec3(1.0, 0.25, 0.45);
uniform vec3 color_deep : source_color = vec3(0.6, 0.02, 0.2);
uniform vec3 crest_own : source_color = vec3(1.0, 0.85, 0.45);
uniform vec3 crest_enemy : source_color = vec3(0.45, 0.2, 1.0);

varying vec3 wpos;
varying float lift;

float visual(vec2 p) {
	vec2 d = p - dent.xy;
	return wave_idle(p) + wave_lift(p, base_y) - dent.z * exp(-dot(d, d) * 1.6);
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
		b += bubbles((wpos + ray * depth - vec3(0.0, wave_time * 0.12, 0.0)) * 1.3) / float(i + 1);
	}

	// Zuckerkristalle, funkeln je nach Blickwinkel; blenden in der Ferne aus.
	vec3 sc = floor(wpos * 26.0);
	float sp = pow(hash(sc + floor(wv * 9.0)), 60.0) * smoothstep(26.0, 8.0, length(VERTEX));

	// Tal dunkel, Kamm hell: die Welle ist auch aus der Ferne lesbar.
	vec3 col = mix(color_deep, color_top, clamp(0.6 + lift * 0.55 + wn.y * 0.15, 0.0, 1.0));
	vec2 crest = wave_crest(wpos.xz, base_y) * smoothstep(0.3, 0.8, wn.y);
	vec2 near = wpos.xz - wave_hot.xy;
	float hot = wave_hot.z * exp(-dot(near, near) * 0.09);
	col = mix(col, crest_own, crest.x * 0.75);
	col = mix(col, crest_enemy, crest.y * 0.7);
	ALBEDO = col;
	ROUGHNESS = 0.14;
	SPECULAR = 0.5;
	CLEARCOAT = 0.7;
	CLEARCOAT_ROUGHNESS = 0.06;
	SSS_STRENGTH = 0.35;
	BACKLIGHT = color_top * 0.25;
	EMISSION = color_top * (fres * 0.22 + b * 0.25) + vec3(1.0, 0.95, 0.9) * sp * 0.8
			+ crest_own * crest.x * (0.12 + hot * 1.3);
}
