// Wogen des kippbaren Meers. Die Formel MUSS identisch zu Sea.swell_at() bleiben.
uniform vec4 swell[6]; // x, z, Radius, Höhe
uniform int swell_count = 0;
uniform float swell_width = 2.4;

float swell_lift(vec2 p) {
	float h = 0.0;
	for (int i = 0; i < swell_count; i++) {
		float k = (distance(p, swell[i].xy) - swell[i].z) / swell_width;
		if (abs(k) > 4.0) { continue; }
		h += swell[i].w * exp(-k * k) * cos(k * 1.9);
	}
	return h;
}
