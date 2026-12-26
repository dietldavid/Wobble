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
	float edge = 772.0 + 24.0 * abs(sin(a * 72.0 * PI)); // Bogenrand
	float hole = dots(a, r, 144.0, edge - 13.0, 5.0);
	hole = min(hole, dots(a, r, 72.0, 742.0, 13.0));
	hole = min(hole, dots(a + 0.5 / 72.0, r, 72.0, 716.0, 8.0));
	hole = min(hole, dots(a, r, 216.0, 690.0, 5.5));
	hole = min(hole, max(abs(r - 668.0) - 6.0, 5.0 - abs(fract(a * 144.0) - 0.5) / 144.0 * TAU * 668.0 * 1.0 - 1.0) );
	if (r > edge || hole < 0.0) { discard; }
	float relief = smoothstep(0.0, 3.0, hole);
	vec3 col = vec3(0.98, 0.97, 1.0) * mix(0.82, 1.0, relief);
	vec3 lit = col * (h_shade * 0.55 + h_sun * max(h_dir.y, 0.12) * h_energy * 0.62);
	vec3 d = normalize(at - CAMERA_POSITION_WORLD);
	float haze = 1.0 - exp(-length(VERTEX) / 2600.0);
	ALBEDO = mix(lit, himmel_grund(normalize(vec3(d.x, 0.0, d.z))), haze);
}
