// Was beim Kippen und Zielen auf beiden Flächen gleich ist. Braucht front, since, aim.
global uniform vec3 klecks_ort;
uniform sampler2D t_water : filter_linear_mipmap_anisotropic, repeat_enable; // Wellen-Steigung, Schaumnetz, Strahlen
uniform sampler2D t_skin2 : filter_linear_mipmap, repeat_enable; // wie t_skin, hier nur die Bläschen

float behind(vec2 p) { return front.z - distance(p, front.xy); } // Meter hinter der Grenze

// Leuchtender Saum der laufenden Grenze
float seam_glow(vec2 p) {
	if (front.z > 3000.0) { return 0.0; }
	float s = behind(p);
	float wide = 1.2 + front.z * 0.012;
	return exp(-pow(s / wide, 2.0)) + 0.4 * exp(-abs(s) / (wide * 3.0));
}

// Gezackte Risse: feines Netz, dessen Linien von 0 an wachsen
float cracks(vec2 p, float k) {
	float net = texture(t_water, p / 21.0).b * 0.75 + texture(t_water, p.yx / 8.3 + 0.3).b * 0.35;
	return smoothstep(1.0 - 0.72 * k, 1.12 - 0.72 * k, net);
}

// Umkreis beim Zielen, wächst mit aim
float aim_zone(vec2 p) {
	float d = distance(p, klecks_ort.xz);
	float r = 15.0 * smoothstep(0.0, 1.0, aim);
	return aim * smoothstep(r, r * 0.55, d);
}

float aim_ring(vec2 p) {
	float d = distance(p, klecks_ort.xz) - 15.0 * smoothstep(0.0, 1.0, aim);
	return aim * exp(-d * d * 6.0);
}
