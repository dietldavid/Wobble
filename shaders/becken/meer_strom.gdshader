shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, specular_disabled;
// Reißendes Wasser auf einem eigenen Netz. UV in Metern: x quer, y in Fließrichtung.
#include "../sugar.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.15, 0.85, 0.8);
uniform vec3 deep : source_color = vec3(0.02, 0.36, 0.6);
uniform vec4 front = vec4(0.0, 0.0, 99999.0, 0.0);
uniform float since = 99.0;
uniform float wave_time = 0.0;
uniform float flow = 8.0; // m/s
uniform float wide = 0.0; // halbe Breite, 0 = kein Uferschaum
varying vec3 at;

float state(vec2 p) {
	float inside = smoothstep(front.z, front.z - 1.5, distance(p, front.xy));
	return mix(1.0 - front.w, front.w, inside);
}

float soft_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sugar_hash(vec3(i, 1.0)), sugar_hash(vec3(i + vec2(1.0, 0.0), 1.0)), f.x),
		mix(sugar_hash(vec3(i + vec2(0.0, 1.0), 1.0)), sugar_hash(vec3(i + vec2(1.0, 1.0), 1.0)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (state(at.xz) > 0.5) { discard; }
	vec2 q = vec2(UV.x * 1.6, UV.y * 0.22 - wave_time * flow * 0.22);
	float streak = smoothstep(0.55, 0.8, soft_noise(q) * 0.6 + soft_noise(q * 2.3 + 4.0) * 0.4);
	float bank = wide > 0.0 ? smoothstep(1.2, 0.0, wide - abs(UV.x)) : 0.0;
	float foam = clamp(streak + bank, 0.0, 1.0);
	float line = smoothstep(1.6, 0.0, abs(distance(at.xz, front.xy) - front.z)) * step(front.z, 200.0);
	ALBEDO = mix(tone, vec3(1.0), foam * 0.9);
	ALPHA = FRONT_FACING ? 0.6 + foam * 0.35 : 0.5 + foam * 0.3;
	EMISSION = (FRONT_FACING ? vec3(0.0) : mix(tone, vec3(1.0), 0.45) * 0.5) + vec3(1.0, 0.95, 0.8) * line * 1.8;
	ROUGHNESS = 0.08;
}
