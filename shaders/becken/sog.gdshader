shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Schaumspirale auf dem Trichter im Meer. Die Tiefe folgt derselben Formel wie Meer.bump_weight().
uniform float tiefe = 0.0; // so weit ist die Mitte abgesackt (m)
uniform float radius = 35.0;
varying vec2 ort;

float korn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, 14.0);
	float b = mod(i.x + 1.0, 14.0);
	vec4 h = fract(sin(vec4(a, b, a, b) * 127.1 + vec4(i.y, i.y, i.y + 1.0, i.y + 1.0) * 311.7) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void vertex() {
	ort = VERTEX.xz;
	float d = length(ort) / radius;
	VERTEX.y -= tiefe * (0.5 + 0.5 * cos(PI * min(d, 1.0))) - 0.25;
}

void fragment() {
	float r = length(ort) / radius;
	float a = atan(ort.y, ort.x) / TAU;
	float k = clamp(tiefe / 15.0, 0.0, 1.0);
	float bogen = 1.7 * log(r + 0.06);
	float unruhe = korn(vec2((a + TIME * 0.1 + bogen) * 14.0, r * 5.0));
	float dreh = a + TIME * (0.25 + 0.5 * k) + bogen + 0.1 * unruhe;
	float arm = 0.5 + 0.5 * cos(dreh * TAU * 4.0);
	float n = korn(vec2(dreh * 14.0, r * 9.0));
	float schaum = smoothstep(0.6, 1.0, arm * 0.55 + n * 0.35 + unruhe * 0.3);
	float loch = smoothstep(0.2, 0.03, r) * k;
	ALBEDO = mix(vec3(0.85, 1.0, 0.98), vec3(0.01, 0.12, 0.2), loch);
	ALPHA = max(schaum * smoothstep(1.0, 0.75, r) * 0.85, loch) * smoothstep(0.0, 0.35, k);
}
