shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;
// Tortenspitze aus Papier: Löcher und Bögen im Kreis.
#include "himmel.gdshaderinc"
uniform float h_energy = 1.5;
varying vec3 at;
varying vec3 local;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local = VERTEX;
}

float dots(float a, float r, float n, float mid, float size) {
	vec2 q = vec2((fract(a * n) - 0.5) / n * TAU * mid, r - mid);
	return length(q) - size;
}

void fragment() {
	float r = length(local.xz);
	float a = atan(local.x, local.z) / TAU + 0.5;
	float fan = abs(sin(a * 40.0 * PI)); // 40 Bögen am Rand
	float edge = 745.0 + 52.0 * sqrt(fan);
	float mid = edge - 17.0;
	float hole = length(vec2((fract(a * 160.0) - 0.5) / 160.0 * TAU * mid, r - mid)) - 7.5; // Lochreihe folgt dem Bogen
	vec2 q = vec2((fract(a * 40.0) - 0.5) / 40.0 * TAU * 745.0, r - 738.0); // Tropfen im Bogen
	hole = min(hole, length(q * vec2(1.0, 0.62)) - 19.0);
	hole = min(hole, length(vec2(abs(q.x) - 34.0, (q.y + 6.0) * 0.55)) - 10.0);
	hole = min(hole, dots(a, r, 120.0, 690.0, 10.0));
	hole = min(hole, dots(a + 0.5 / 120.0, r, 120.0, 667.0, 8.0));
	if (r > edge || hole < 0.0) { discard; }
	float relief = smoothstep(0.0, 3.0, hole);
	vec3 col = vec3(0.98, 0.97, 1.0) * mix(0.68, 1.0, relief);
	vec3 lit = col * (h_shade * 0.55 + h_sun * max(h_dir.y, 0.12) * h_energy * 0.62);
	vec3 d = normalize(at - CAMERA_POSITION_WORLD);
	float haze = 1.0 - exp(-length(VERTEX) / 2600.0);
	ALBEDO = mix(lit, himmel_grund(normalize(vec3(d.x, 0.0, d.z))), haze);
}
