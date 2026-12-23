// Wellenfeld im Shader. Die Formel MUSS identisch zu lift() und idle() in
// scripts/core/waves.gd bleiben; der Test "formel" vergleicht beide.
const int WAVE_MAX = 16;
const float WAVE_RIPPLE = 1.9;

uniform vec4 wave_a[16]; // x, z, Radius, Stärke
uniform vec4 wave_b[16]; // Höhe des Ursprungs, Breite, Art (0 Gegner, 1 Spieler, 2 stachelig), frei
uniform int wave_count = 0;
uniform float wave_time = 0.0;
uniform vec3 wave_hot = vec3(0.0); // x, z, Helligkeit: hier ist ein Wellensprung möglich

float wave_reach(float wave_y, float base_y) {
	if (base_y >= 9000.0) { return 1.0; } // Gelände
	return 1.0 - smoothstep(2.0, 4.0, abs(wave_y - base_y));
}

float wave_idle(vec2 p) {
	return 0.05 * sin(p.x * 0.9 + wave_time * 1.7) * sin(p.y * 0.8 + wave_time * 1.3);
}

float wave_lift(vec2 p, float base_y) {
	float h = 0.0;
	for (int i = 0; i < wave_count; i++) {
		float k = (distance(p, wave_a[i].xy) - wave_a[i].z) / wave_b[i].y;
		if (abs(k) > 4.0) { continue; }
		h += wave_a[i].w * exp(-k * k) * cos(k * WAVE_RIPPLE) * wave_reach(wave_b[i].x, base_y);
	}
	return h;
}

// Schmale Linie genau auf dem Kamm: x = eigene Wellen, y = Gegner, z = stachelig.
vec3 wave_crest(vec2 p, float base_y) {
	vec3 c = vec3(0.0);
	for (int i = 0; i < wave_count; i++) {
		float k = (distance(p, wave_a[i].xy) - wave_a[i].z) / (wave_b[i].y * 0.3);
		float v = exp(-k * k) * smoothstep(0.15, 0.7, wave_a[i].w) * wave_reach(wave_b[i].x, base_y);
		c += v * (wave_b[i].z > 1.5 ? vec3(0.0, 0.0, 1.0) : (wave_b[i].z > 0.5 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	}
	return min(c, vec3(1.0));
}
