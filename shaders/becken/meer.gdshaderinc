// Kippbares Meer: Form der Oberfläche und Farbgrenze, gemeinsam für fest und flüssig.
#include "meer_form.gdshaderinc"
#include "../sugar.gdshaderinc"

uniform vec3 tone : source_color = vec3(0.15, 0.85, 0.8);
uniform vec3 deep : source_color = vec3(0.02, 0.36, 0.6);
uniform vec3 skin : source_color = vec3(1.0, 0.8, 0.34);
uniform vec3 fold : source_color = vec3(1.0, 0.6, 0.2);
uniform vec3 bowl = vec3(0.0, 0.0, 1e6); // Mitte (x, z) und Radius der Schüssel
uniform vec4 front = vec4(0.0, 0.0, 99999.0, 0.0); // x, z, Radius, neuer Zustand (1 = fest)
uniform float since = 99.0; // Sekunden seit dem Kippen
uniform float aim = 0.0; // 0..1, während der Spieler zielt

uniform vec4 thin[8]; // x, z, Radius, Risse
uniform int thin_count = 0;
uniform vec4 hole_rect[8]; // x0, z0, x1, z1
uniform int hole_rect_count = 0;
uniform vec4 hole_round[8]; // x, z, Radius
uniform int hole_round_count = 0;
uniform vec4 dry_rect[8]; // hier ist kein Meer
uniform int dry_count = 0;

varying vec3 at;
varying float lift;

float state(vec2 p) {
	float inside = smoothstep(front.z, front.z - 1.5, distance(p, front.xy));
	return mix(1.0 - front.w, front.w, inside);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 d = w.xz - bowl.xy;
	float r = length(d);
	if (r > bowl.z) { w.xz = bowl.xy + d * (bowl.z / r); } // außerhalb der Schüssel zusammenfalten
	float s = state(w.xz);
	float h = surface_height(w.xz, s);
	float e = 0.15;
	vec3 n = normalize(vec3(h - surface_height(w.xz + vec2(e, 0.0), s), e, h - surface_height(w.xz + vec2(0.0, e), s)));
	lift = h;
	at = w + vec3(0.0, h, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}

float soft_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = sugar_hash(vec3(i, 1.0));
	float b = sugar_hash(vec3(i + vec2(1.0, 0.0), 1.0));
	float c = sugar_hash(vec3(i + vec2(0.0, 1.0), 1.0));
	float d = sugar_hash(vec3(i + vec2(1.0, 1.0), 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float box_gap(vec2 p, vec4 r) { // Abstand zum Rechteck, negativ = innen
	vec2 q = max(r.xy - p, p - r.zw);
	return max(q.x, q.y);
}

// Zackiger Rand eines runden Lochs: Abstand, negativ = im Loch.
float round_gap(vec2 p, vec4 c) {
	vec2 d = p - c.xy;
	float a = atan(d.y, d.x);
	float teeth = floor(clamp(c.z * 5.0, 7.0, 26.0));
	float k = a / TAU * teeth;
	float i = floor(k);
	float tip_a = sugar_hash(vec3(mod(i, teeth), c.xy));
	float tip_b = sugar_hash(vec3(mod(i + 1.0, teeth), c.xy));
	return length(d) - c.z * (0.96 + 0.16 * (mix(tip_a, tip_b, fract(k)) - 0.5));
}

// Abstand zum nächsten Loch in der Haut, negativ = im Loch.
float hole_gap(vec2 p) {
	float g = 1e3;
	for (int i = 0; i < hole_rect_count; i++) { g = min(g, box_gap(p, hole_rect[i])); }
	for (int i = 0; i < hole_round_count; i++) { g = min(g, round_gap(p, hole_round[i])); }
	return g;
}

bool is_dry(vec2 p) {
	for (int i = 0; i < dry_count; i++) { if (box_gap(p, dry_rect[i]) < 0.0) { return true; } }
	return false;
}

// Puddinghaut: weiche, kurze Runzeln, die sich an Wogen und Rand stauchen. Nur ein Höhenrelief, keine Linien.
float folds(vec2 p) {
	vec2 warp = vec2(soft_noise(p * 0.35), soft_noise(p * 0.35 + 7.3)) * 1.6;
	float patches = smoothstep(0.35, 0.8, soft_noise(p * 0.13 + 3.0));
	float a = soft_noise(p * vec2(0.9, 2.4) + warp * 2.0);
	float b = soft_noise(p.yx * vec2(1.1, 3.1) + warp.yx * 2.4 + 5.0);
	return (a * 0.6 + b * 0.4) * (0.25 + 0.75 * patches);
}

// Sahnelinien: auf dem flüssigen Meer treiben sie, im festen sind sie eingefroren (t = 0).
float cream_net(vec2 p, float t) {
	vec2 q = p * 0.5;
	return abs(sin(q.x + sin(q.y * 1.3 + t * 0.8)) * sin(q.y * 1.1 + sin(q.x * 0.9 - t * 0.6)));
}

// Gezackte Risse, die von der Mitte einer Stelle nach außen laufen: x = Riss, y = Lage im Fleck (1 Mitte, 0 Rand)
vec2 crack_star(vec2 p, vec4 c) {
	vec2 d = p - c.xy;
	float r = length(d) / max(c.z, 0.01);
	if (r > 1.0) { return vec2(0.0); }
	float a = atan(d.y, d.x) + (soft_noise(d * 2.2 + c.xy) - 0.5) * 0.9 + (soft_noise(d * 5.0) - 0.5) * 0.35;
	float rays = 9.0;
	float k = abs(fract(a / TAU * rays + 0.5) - 0.5) / rays * TAU * r * c.z;
	float ring = abs(fract(r * 3.0 + (soft_noise(d * 1.7 + 4.0) - 0.5) * 1.2) - 0.5) / 3.0 * c.z;
	float line = smoothstep(0.07, 0.02, min(k, ring + step(c.w * 0.8, r) * 9.0));
	return vec2(line * smoothstep(0.0, 0.12, c.w * 1.1 - r), smoothstep(1.0, 0.75, r));
}
