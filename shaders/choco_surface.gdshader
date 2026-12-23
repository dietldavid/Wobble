shader_type spatial;
// Begehbare Schokolade: fließend, mit Sahneschlieren.
#include "surface.gdshaderinc"

float swirl(vec2 p) {
	float t = wave_time * 0.25;
	vec2 d = p - dent.xy;
	p += d * dent.z * 5.0 * exp(-dot(d, d) * 0.5); // Klecks verzieht die Schlieren
	for (int i = 1; i < 4; i++) {
		float f = float(i);
		p += 0.75 / f * vec2(sin(p.y * 0.55 * f + t), cos(p.x * 0.5 * f - t * 0.8));
	}
	return sin(p.x * 0.8 + p.y * 0.5);
}

void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float e = 0.12;
	float s = swirl(wpos.xz);
	vec3 bump = vec3(s - swirl(wpos.xz + vec2(e, 0.0)), 0.0, s - swirl(wpos.xz + vec2(0.0, e)));
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump * 0.35 * wn.y, 0.0)).xyz);
	float cream = smoothstep(0.72, 0.9, s) * smoothstep(0.2, 0.7, wn.y);
	vec3 col = mix(mix(color_deep, color_top, clamp(0.45 + lift * 0.5 + s * 0.15, 0.0, 1.0)), vec3(0.93, 0.76, 0.56), cream * 0.8);
	vec3 glow = apply_crest(col, wn.y);
	ALBEDO = col;
	ROUGHNESS = 0.2;
	SPECULAR = 0.45;
	CLEARCOAT = 0.5;
	CLEARCOAT_ROUGHNESS = 0.08;
	EMISSION = color_top * 0.04 + glow;
}
