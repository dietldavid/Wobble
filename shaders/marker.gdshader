shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;

#include "wave.gdshaderinc"

uniform float base_y = 0.0;
uniform float follow = 0.0;
uniform float strength = 0.0; // 0 = am Boden, 1 = hoch in der Luft
uniform float danger = 0.0;
uniform float spread = 1.0;

varying vec2 q;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	q = VERTEX.xz;
	VERTEX.y += 0.05 + follow * (wave_idle(w.xz) + wave_lift(w.xz, base_y));
}

void fragment() {
	float d = length(q);
	float blob = smoothstep(0.55, 0.15, d) * mix(0.38, 0.5, strength);
	float r = 0.62 * spread;
	float ring = smoothstep(0.075, 0.04, abs(d - r)) * strength;
	float rim = smoothstep(0.14, 0.07, abs(d - r)) * strength * 0.5;
	vec3 tint = mix(vec3(1.0, 1.0, 0.9), vec3(1.0, 0.12, 0.1), danger);
	ALBEDO = mix(vec3(0.16, 0.02, 0.08), tint, ring);
	ALPHA = max(max(blob, ring * 0.95), rim);
}
