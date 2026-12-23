// Wellenfeld im Shader. Die Formel MUSS identisch zu lift() und idle() in
// scripts/core/waves.gd bleiben; der Test "formel" vergleicht beide.
const int WAVE_MAX = 16;
const float WAVE_RIPPLE = 1.9;

uniform vec4 wave_a[16]; // x, z, Radius, Stärke
uniform vec4 wave_b[16]; // Höhe des Ursprungs, Breite, 1 = vom Spieler, frei
uniform int wave_count = 0;
uniform float wave_time = 0.0;
uniform vec3 wave_hot = vec3(0.0); // x, z, Helligkeit: hier ist ein Wellensprung möglich

float wave_reach(float wave_y, float base_y) {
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

// Schmale Linie genau auf dem Kamm: x = eigene Wellen, y = Wellen der Gegner.
vec2 wave_crest(vec2 p, float base_y) {
	vec2 c = vec2(0.0);
	for (int i = 0; i < wave_count; i++) {
		float k = (distance(p, wave_a[i].xy) - wave_a[i].z) / (wave_b[i].y * 0.3);
		float v = exp(-k * k) * smoothstep(0.15, 0.7, wave_a[i].w) * wave_reach(wave_b[i].x, base_y);
		c += wave_b[i].z > 0.5 ? vec2(v, 0.0) : vec2(0.0, v);
	}
	return min(c, vec2(1.0));
}
