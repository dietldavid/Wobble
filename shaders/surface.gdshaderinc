// Gemeinsame Verformung aller Inseloberflächen (Gelee, Schokolade, Karamell).
#include "wave.gdshaderinc"

uniform float base_y = 0.0; // Ruhehöhe der Insel
uniform float gain = 1.0; // wie stark dieses Material Wellen mitmacht
uniform vec4 dent = vec4(0.0); // x, z, Tiefe (nur Optik)
uniform vec3 color_top : source_color = vec3(1.0, 0.25, 0.45);
uniform vec3 color_deep : source_color = vec3(0.6, 0.02, 0.2);
uniform vec3 crest_own : source_color = vec3(1.0, 0.8, 0.3);
uniform vec3 crest_enemy : source_color = vec3(0.45, 0.15, 1.0);

varying vec3 wpos;
varying float lift;
varying float rim; // 1 am Inselrand, 0 innen

float surface_height(vec2 p) {
	vec2 d = p - dent.xy;
	return (wave_idle(p) + wave_lift(p, base_y)) * gain - dent.z * exp(-dot(d, d) * 1.6);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = COLOR.r;
	float h = surface_height(w.xz);
	float e = 0.08;
	float dx = (surface_height(w.xz + vec2(e, 0.0)) - h) / e;
	float dz = (surface_height(w.xz + vec2(0.0, e)) - h) / e;
	NORMAL = normalize(NORMAL - vec3(dx, 0.0, dz) * max(NORMAL.y, 0.0) * k);
	VERTEX.y += h * k;
	lift = h * k;
	rim = COLOR.g;
	wpos = w + vec3(0.0, h * k, 0.0);
}

// Färbt Wellenkämme ein; gibt das Leuchten zurück.
vec3 apply_crest(inout vec3 col, float up) {
	vec3 crest = wave_crest(wpos.xz, base_y) * smoothstep(0.3, 0.8, up) * min(gain * 1.2, 1.0);
	vec2 near = wpos.xz - wave_hot.xy;
	float hot = wave_hot.z * exp(-dot(near, near) * 0.09);
	col = mix(col, crest_own, crest.x * 0.7);
	col = mix(col, crest_enemy, crest.y * 0.7);
	// Stachelwelle: rot-weiße Zacken
	vec2 z = fract(wpos.xz * 1.6) - 0.5;
	col = mix(col, mix(vec3(1.0, 0.02, 0.05), vec3(1.0, 0.85, 0.85), step(abs(z.x) + abs(z.y), 0.32)), crest.z);
	return crest_own * crest.x * (0.1 + hot * 1.4) + crest_enemy * crest.y * 0.15 + vec3(1.0, 0.05, 0.05) * crest.z * 0.6;
}
