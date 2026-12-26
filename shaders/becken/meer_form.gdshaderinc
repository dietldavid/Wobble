// Höhe der Oberfläche des kippbaren Meers. MUSS Meer.level() (flüssig) und Meer.skin.height() (fest)
// in scripts/becken/meer.gd gleichen, Test b90-formel.
#include "../wave.gdshaderinc"
#include "../swell.gdshaderinc"

uniform float base_y = 0.0; // Pegel
uniform float sway = 1.0; // Seegang
uniform vec4 bump[4]; // wandernde Hügel: x, z, Radius, Höhe
uniform vec4 bump_dir[4]; // Richtung x, z, Tempo
uniform int bump_count = 0;

float bump_lift(vec2 p) {
	float h = 0.0;
	for (int i = 0; i < bump_count; i++) {
		float d = distance(p, bump[i].xy) / max(bump[i].z, 0.01);
		if (d < 1.0) { h += bump[i].w * (0.5 + 0.5 * cos(PI * d)); }
	}
	return h;
}

float sway_lift(vec2 p) {
	float t = wave_time;
	return sway * (0.085 * sin(dot(p, vec2(0.21, 0.09)) + t * 1.05) + 0.06 * sin(dot(p, vec2(-0.13, 0.37)) - t * 1.3 + 1.7)
		+ 0.035 * sin(dot(p, vec2(0.62, -0.41)) + t * 1.9 + 0.6) + 0.02 * sin(dot(p, vec2(0.9, 1.13)) - t * 2.5));
}

// s = 1 fest, 0 flüssig
float surface_height(vec2 p, float s) {
	float live = wave_lift(p, base_y);
	return swell_lift(p) + bump_lift(p) + mix(live * 0.6 + sway_lift(p), live + wave_idle(p), s);
}
