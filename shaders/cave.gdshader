shader_type spatial;
render_mode cull_back;
// Lakritzfels: fast schwarz, bis ein Echo darüberläuft und Zuckeradern aufleuchten lässt.
#include "wave.gdshaderinc"
uniform vec3 color_top : source_color = vec3(0.16, 0.1, 0.2);
uniform vec3 color_deep : source_color = vec3(0.05, 0.03, 0.08);
uniform vec3 vein : source_color = vec3(0.35, 0.95, 1.0);
uniform float base_y = 0.0;
uniform float gain = 1.0;
uniform vec4 dent = vec4(0.0);
uniform float moves = 1.0; // 0 = Wand
uniform vec4 echo_a[8]; // Ursprung, Radius
uniform float echo_b[8]; // Stärke
uniform int echo_count = 0;
varying vec3 at;
varying vec3 wn;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (moves > 0.5) {
		float h = (wave_idle(w.xz) + wave_lift(w.xz, base_y)) * gain;
		float e = 0.15;
		float hx = (wave_idle(w.xz + vec2(e, 0.0)) + wave_lift(w.xz + vec2(e, 0.0), base_y)) * gain;
		float hz = (wave_idle(w.xz + vec2(0.0, e)) + wave_lift(w.xz + vec2(0.0, e), base_y)) * gain;
		VERTEX.y += h;
		w.y += h;
		NORMAL = normalize(NORMAL - vec3(hx - h, 0.0, hz - h) / e);
	}
	at = w;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float cell(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 g = vec3(float(x), float(y), float(z));
		vec3 q = i + g;
		vec3 o = fract(sin(vec3(dot(q, vec3(127.1, 311.7, 74.7)), dot(q, vec3(269.5, 183.3, 246.1)), dot(q, vec3(113.5, 271.9, 124.6)))) * 43758.5);
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return d2 - d1;
}

void fragment() {
	float c = cell(at * 0.55);
	float line = smoothstep(0.09, 0.0, c);
	float shine = 0.0;
	for (int i = 0; i < echo_count; i++) {
		float d = echo_a[i].w - distance(at, echo_a[i].xyz);
		shine += (exp(-d * d * 1.2) * 1.4 + step(0.0, d) * exp(-d * 0.16) * 0.55) * echo_b[i];
	}
	ALBEDO = mix(color_deep, color_top, smoothstep(0.0, 0.5, c) * 0.8 + 0.2 * clamp(wn.y, 0.0, 1.0));
	ROUGHNESS = 0.32;
	SPECULAR = 0.55;
	EMISSION = vein * line * (0.035 + shine * 1.5) + vein * shine * 0.07;
}
