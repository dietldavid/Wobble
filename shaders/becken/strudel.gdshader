shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Trichterwand: Limonade, die sich nach unten immer schneller dreht.
uniform vec3 mitte;
uniform float wave_time_scale = 1.0;
varying vec3 ort;

float korn(vec2 p, float rund) {
	vec2 i = floor(p);
	float x0 = mod(i.x, rund);
	float x1 = mod(i.x + 1.0, rund);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(vec2(x0, i.y), vec2(127.1, 311.7)), dot(vec2(x1, i.y), vec2(127.1, 311.7)), dot(vec2(x0, i.y + 1.0), vec2(127.1, 311.7)), dot(vec2(x1, i.y + 1.0), vec2(127.1, 311.7)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void vertex() {
	ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 d = ort - mitte;
	float a = atan(d.z, d.x) / TAU;
	float tief = clamp((166.0 - d.y) / 110.0, 0.0, 1.0);
	float lauf = a * 24.0 - TIME * (3.0 + 5.0 * tief) - tief * 30.0;
	float s1 = korn(vec2(lauf * 0.5, tief * 46.0), 12.0);
	float s2 = korn(vec2(lauf * 1.5 + 7.0, tief * 90.0), 36.0);
	float streif = smoothstep(0.42, 0.85, s1 * 0.65 + s2 * 0.45);
	vec3 oben = vec3(0.05, 0.36, 0.46);
	vec3 unten = vec3(0.1, 0.95, 0.85);
	vec3 col = mix(oben, unten, tief * tief) + vec3(0.55, 0.95, 0.9) * streif * (0.25 + 0.5 * tief);
	float schaum = smoothstep(0.8, 0.95, s2) * 0.5;
	col += vec3(schaum);
	float rand = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	col += vec3(0.25, 0.5, 0.7) * rand * 0.5;
	ALBEDO = col * 0.85;
}
