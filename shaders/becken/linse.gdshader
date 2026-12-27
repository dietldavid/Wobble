shader_type canvas_item;
// Tropfen auf der Linse nach dem Auftauchen: erst ein Schwall, dann einzelne Tropfen, die ablaufen.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float age = 0.0; // Sekunden
uniform float roll = 0.0; // Zufall je Auftauchen

vec2 hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

vec3 drops(vec2 uv, float cells, float slide) { // xy = Versatz, z = Glanz
	vec2 g = uv * cells;
	vec3 best = vec3(0.0);
	for (int i = 0; i < 9; i++) {
		vec2 c = floor(g) + vec2(float(i % 3), float(i / 3)) - 1.0;
		vec2 h = hash2(c + roll);
		vec2 h2 = hash2(c + roll + 17.0);
		float gone = smoothstep(h2.x * 1.1, h2.x * 1.1 + 0.4, age);
		float r = mix(0.07, 0.36, h2.y * h2.y * h2.y) * (1.0 - gone) * step(0.85, h.x);
		vec2 d = g - (c + 0.2 + 0.6 * h);
		d.y -= slide * age * age * h2.y * cells * 0.03;
		d.y *= d.y < 0.0 ? 0.62 : 1.0;
		float k = length(d) / max(r, 0.001);
		if (k < 1.0) { best = vec3(d / max(r, 0.001) * (0.35 + k * k), smoothstep(1.0, 0.75, k)); }
	}
	return best;
}

void fragment() {
	vec2 uv = UV * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec3 a = drops(uv, 8.0, 1.0);
	vec3 b = drops(uv + 3.7, 17.0, 0.3);
	vec3 d = a.z > 0.0 ? a : b * vec3(0.5, 0.5, 0.8);
	float film = smoothstep(0.55, 0.0, age); // Wasserfilm läuft nach unten ab
	float curtain = smoothstep(-0.25, 0.15, uv.y - age * 2.4 + 0.06 * sin(uv.x * 21.0 + roll) + 0.04 * sin(uv.x * 47.0));
	vec2 wash = vec2(sin(uv.y * 24.0 + uv.x * 9.0), cos(uv.x * 19.0)) * 0.012 * film * curtain;
	vec3 col = textureLod(screen_tex, SCREEN_UV - d.xy * 0.06 * d.z + wash, 0.0).rgb;
	float edge = d.z * smoothstep(0.5, 1.1, length(d.xy));
	col = col * (1.0 - edge * 0.1) + vec3(0.9, 1.0, 1.0) * d.z * smoothstep(0.3, 0.0, distance(d.xy, vec2(-0.2, -0.26))) * 0.3;
	COLOR = vec4(col, 1.0);
}
