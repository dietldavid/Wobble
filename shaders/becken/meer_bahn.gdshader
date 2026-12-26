shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Dieselbe Strecke im festen Zustand: glatte Puddingbahn. UV in Metern: x quer, y entlang.
#include "../sugar.gdshaderinc"
uniform vec3 skin : source_color = vec3(1.0, 0.8, 0.34);
uniform vec3 fold : source_color = vec3(1.0, 0.6, 0.2);
uniform vec4 front = vec4(0.0, 0.0, 99999.0, 1.0);
uniform float since = 99.0;
uniform float wave_time = 0.0;
uniform float flow = 8.0;
uniform float wide = 0.0;
varying vec3 at;

float state(vec2 p) {
	float inside = smoothstep(front.z, front.z - 1.5, distance(p, front.xy));
	return mix(1.0 - front.w, front.w, inside);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (state(at.xz) <= 0.5) { discard; }
	float ribs = sin(UV.x * 5.0 + sin(UV.y * 0.6) * 0.8) * 0.5 + 0.5;
	float line = smoothstep(1.6, 0.0, abs(distance(at.xz, front.xy) - front.z)) * step(front.z, 200.0);
	ALBEDO = mix(skin, fold, ribs * 0.18);
	EMISSION = vec3(1.0, 0.95, 0.8) * line * 1.8;
	ROUGHNESS = 0.16;
	CLEARCOAT = 0.8;
	CLEARCOAT_ROUGHNESS = 0.1;
}
