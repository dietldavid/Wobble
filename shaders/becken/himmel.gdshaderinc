// Himmelsfarbe in eine Richtung. Himmel, Wasserspiegelung, Fenster von unten und Ferndunst benutzen
// dieselbe Funktion. Die Werte setzt scripts/becken/lichtwelt.gd an allen angemeldeten Materialien.
uniform vec3 h_top : source_color = vec3(0.05, 0.3, 0.85);
uniform vec3 h_mid : source_color = vec3(0.3, 0.62, 0.98);
uniform vec3 h_low : source_color = vec3(0.86, 0.93, 1.0);
uniform vec3 h_sun : source_color = vec3(1.0, 0.94, 0.8); // Sonnenlicht auf Wolken, Hof
uniform vec3 h_shade : source_color = vec3(0.7, 0.72, 0.95); // Wolkenschatten
uniform vec3 h_dir = vec3(0.3, 0.8, 0.5); // zur Sonne
uniform float h_glow = 0.5; // Stärke des Hofs
uniform float h_evening = 0.0; // 0 Tagessonne, 1 tiefe Abendsonne in den Wolken
uniform float h_stars = 0.0;
uniform sampler2D h_clouds : filter_linear_mipmap, repeat_enable;

vec2 wolken_uv(vec3 d) {
	return vec2(atan(d.x, d.z) / TAU, 1.0 - sqrt(clamp((d.y + 0.04) / 1.04, 0.0, 1.0)));
}

// Verlauf und Sonnenhof ohne Wolken
vec3 himmel_grund(vec3 d) {
	float h = max(d.y, 0.0);
	vec3 col = mix(h_low, h_mid, smoothstep(0.0, 0.26, h));
	col = mix(col, h_top, smoothstep(0.1, 0.85, h));
	float s = max(dot(d, h_dir), 0.0);
	float near = 1.0 - smoothstep(0.0, 0.5, h);
	return col + h_sun * h_glow * (pow(s, 6.0) * 0.28 * (0.35 + 0.65 * near) + pow(s, 48.0) * 0.4);
}

vec3 himmel(vec3 d, float lod) {
	vec3 col = himmel_grund(d);
	vec4 c = textureLod(h_clouds, wolken_uv(d), lod);
	if (c.a > 0.004) {
		float s = max(dot(d, h_dir), 0.0);
		float lit = mix(c.r, c.g, h_evening);
		vec3 puff = h_shade * mix(0.5, 1.0, c.b) + h_sun * lit * (0.62 + 0.9 * pow(s, 5.0) * h_glow);
		puff += h_sun * pow(s, 10.0) * (1.0 - c.a) * 2.2 * h_glow; // helle Kante gegen die Sonne
		float haze = smoothstep(0.2, 0.0, d.y) * 0.62;
		col = mix(col, mix(puff, h_low, haze), smoothstep(0.02, 0.9, c.a));
	}
	return col;
}
