shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// Ferne Torten, Sahnegipfel, Ballons: einfaches Licht, helle Kante, Dunst in Himmelsfarbe.
#include "himmel.gdshaderinc"
uniform float h_energy = 1.5;
instance uniform vec3 tint : source_color = vec3(1.0);
varying vec3 at;
varying vec3 n;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	n = dot(n, n) > 1e-8 ? normalize(n) : vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec3 d = normalize(at - CAMERA_POSITION_WORLD);
	float far = distance(at, CAMERA_POSITION_WORLD);
	vec3 m = dot(n, n) > 1e-6 ? normalize(n) : vec3(0.0, 1.0, 0.0);
	if (dot(m, d) > 0.0) { m = -m; }
	vec3 col = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2)) * tint;
	float nl = clamp((dot(m, h_dir) + 0.25) / 1.25, 0.0, 1.0);
	vec3 light = mix(h_shade, h_mid, 0.25) * (0.68 + 0.25 * m.y) + h_sun * nl * h_energy * 0.8;
	float rim = pow(clamp(1.0 - dot(m, -d), 0.0, 1.0), 3.0) * (0.25 + 0.75 * pow(max(dot(d, h_dir), 0.0), 2.0));
	vec3 lit = col * light + h_sun * rim * 0.45;
	float haze = 1.0 - exp(-max(far - 120.0, 0.0) / 7500.0);
	haze = max(haze, smoothstep(60.0, -20.0, at.y) * 0.6 * step(500.0, far)); // Fuß verschwindet im Wolkenmeer
	ALBEDO = mix(lit, himmel_grund(normalize(vec3(d.x, max(d.y, 0.0), d.z))), haze);
}
