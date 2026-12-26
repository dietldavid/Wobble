shader_type sky;
// Bonbonhimmel mit Zuckerwattewolken.
uniform vec3 top : source_color = vec3(0.2, 0.55, 1.0);
uniform vec3 horizon : source_color = vec3(1.0, 0.8, 0.75);
uniform vec3 cloud : source_color = vec3(1.0, 0.93, 0.95);
uniform vec3 cloud_shade : source_color = vec3(1.0, 0.65, 0.78);
uniform float cover = 0.5;
uniform float stars = 0.0;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}

float puffs(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 5; i++) {
		v += a * (1.0 - abs(noise(p) * 2.0 - 1.0) * 0.55 - 0.2);
		p = p * 2.03 + 7.1;
		a *= 0.47;
	}
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec3 col = mix(horizon, top, pow(smoothstep(0.0, 0.62, h), 0.65));
	if (d.y > 0.0) {
		// Wolkenband rund um den Horizont, nach oben ausgedünnt
		vec2 p = vec2(atan(d.x, d.z) * 3.2, h * 7.5) + vec2(TIME * 0.012, 0.0);
		float shape = puffs(p);
		float gate = 1.0 - cover + smoothstep(0.02, 0.55, h) * 0.42;
		float m = smoothstep(gate, gate + 0.07, shape);
		float lit = smoothstep(0.0, 0.16, shape - puffs(p + vec2(0.1, 0.22)) + 0.07);
		col = mix(col, mix(cloud_shade, cloud, lit), m * smoothstep(0.0, 0.05, h) * 0.95);
	}
	float sun = max(dot(d, LIGHT0_DIRECTION), 0.0);
	col += LIGHT0_COLOR * (pow(sun, 900.0) * 3.0 + pow(sun, 24.0) * 0.22);
	if (stars > 0.0 && d.y > 0.02) {
		vec3 g = d * 90.0;
		vec3 c = floor(g);
		float s = hash2(c.xy + c.z * 17.3);
		float dot_size = smoothstep(0.32, 0.0, length(fract(g) - 0.5));
		float clear = 1.0 - smoothstep(0.35, 0.75, dot(col, vec3(0.6)));
		col += vec3(1.0, 0.92, 0.75) * step(0.985, s) * dot_size * (0.7 + 0.3 * sin(TIME * 3.0 + s * 900.0)) * stars * clear * 1.6 * smoothstep(0.02, 0.2, d.y);
	}
	COLOR = col;
}
