shader_type sky;
// Himmel des Puddingbeckens: Verlauf, Zuckerwatte-Wolken, Sonne mit Hof, Sterne, Milchstraße, Kipferlmond.
#include "himmel.gdshaderinc"
uniform float moon = 0.0;
uniform vec3 moon_dir = vec3(0.4, 0.5, -0.8);
uniform float night_time = 0.0; // Funkeln

float hash1(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash1(i), hash1(i + vec3(1, 0, 0)), f.x), mix(hash1(i + vec3(0, 1, 0)), hash1(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash1(i + vec3(0, 0, 1)), hash1(i + vec3(1, 0, 1)), f.x), mix(hash1(i + vec3(0, 1, 1)), hash1(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float star_layer(vec3 d, float size, float chance) {
	vec3 g = d * size;
	vec3 c = floor(g);
	float s = hash1(c);
	vec3 o = vec3(hash1(c + 3.1), hash1(c + 5.7), hash1(c + 9.2)) * 0.5 + 0.25;
	float r = length(fract(g) - o);
	return step(1.0 - chance, s) * (smoothstep(0.16, 0.0, r) + 0.35 * smoothstep(0.32, 0.0, r)) * (0.65 + 0.35 * sin(night_time * 2.4 + s * 5000.0));
}

void sky() {
	vec3 d = EYEDIR;
	vec3 col;
	if (AT_CUBEMAP_PASS) {
		col = himmel(d, 3.0);
	} else {
		float a = textureLod(h_clouds, wolken_uv(d), 0.0).a;
		col = himmel(d, 0.0);
		float s = dot(d, h_dir);
		float free = (1.0 - a) * (1.0 - a);
		col += h_sun * smoothstep(0.99925, 0.99965, s) * 2.4 * free * step(-0.02, h_dir.y) * (1.0 - h_stars);
		if (h_stars > 0.01 && d.y > 0.0) {
			vec3 lane = normalize(vec3(0.55, 0.42, 0.72));
			float band = exp(-pow(dot(d, lane) * 3.6, 2.0));
			float cloudy = noise3(d * 5.0) * 0.55 + noise3(d * 13.0) * 0.3 + noise3(d * 31.0) * 0.15;
			float milky = band * smoothstep(0.32, 0.8, cloudy);
			float shine = star_layer(d, 70.0, 0.03) * 1.5 + star_layer(d, 130.0, 0.03 + band * 0.06) + star_layer(d, 230.0, 0.02 + band * 0.1) * 0.6;
			vec3 tint = mix(vec3(1.0, 0.86, 0.68), vec3(0.72, 0.86, 1.0), hash1(floor(d * 70.0)));
			col += (tint * shine * 1.5 + vec3(0.34, 0.2, 0.6) * milky * 0.4 + vec3(0.12, 0.3, 0.5) * milky * milky * 0.55) * h_stars * free * smoothstep(0.02, 0.3, d.y);
		}
		if (moon > 0.01) { // Vanillekipferl mit Zucker
			vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), moon_dir));
			vec3 y = cross(moon_dir, x);
			vec2 q = vec2(dot(d, x), dot(d, y)) / 0.055;
			q = vec2(0.86 * q.x + 0.5 * q.y, -0.5 * q.x + 0.86 * q.y);
			float r = length(q);
			float hole = length(q - vec2(0.46, 0.0));
			float ahead = step(0.0, dot(d, moon_dir));
			float body = smoothstep(1.02, 0.97, r) * smoothstep(0.76, 0.81, hole) * ahead;
			float relief = clamp((hole - 0.78) * 1.7, 0.0, 1.0) * clamp((1.0 - r) * 3.0, 0.0, 1.0);
			float grain = noise3(vec3(q * 16.0, 1.0));
			col = mix(col, vec3(1.0, 0.85, 0.56) * (0.65 + 0.75 * sqrt(relief)) + vec3(0.3) * smoothstep(0.55, 0.8, grain), body * moon * free);
			col += vec3(0.5, 0.5, 0.85) * exp(-r * 0.9) * 0.3 * moon * ahead;
		}
	}
	COLOR = col;
}
