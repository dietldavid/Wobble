shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, specular_schlick_ggx;
// Oberfläche der Limonade: von oben glänzend, von unten hell durchscheinend.
#include "wave.gdshaderinc"
uniform vec3 tone : source_color = vec3(1.0, 0.86, 0.35);
uniform float base_y = 0.0;
varying vec3 at;

float rise(vec2 p) {
	return wave_lift(p, base_y) * 0.6 + 0.07 * sin(p.x * 0.7 + wave_time * 1.3) + 0.06 * sin(p.y * 0.9 - wave_time * 1.1 + p.x * 0.3);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = rise(w.xz);
	float e = 0.2;
	NORMAL = normalize(vec3(h - rise(w.xz + vec2(e, 0.0)), e, h - rise(w.xz + vec2(0.0, e))));
	VERTEX.y += h;
	at = w;
}

void fragment() {
	vec2 q = at.xz * 0.55;
	float net = abs(sin(q.x + sin(q.y * 1.3 + wave_time * 0.8)) * sin(q.y * 1.1 + sin(q.x * 0.9 - wave_time * 0.6)));
	net = smoothstep(0.16, 0.0, net);
	ALBEDO = mix(tone, vec3(1.0), net * 0.45);
	ALPHA = FRONT_FACING ? 0.72 : 0.5 + net * 0.35;
	EMISSION = FRONT_FACING ? tone * net * 0.15 : mix(tone, vec3(1.0), 0.4) * (0.5 + net * 0.8);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
