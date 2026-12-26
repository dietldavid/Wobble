// Kippbares Meer: flüssig (klar, glänzend) oder fest (matte Puddinghaut mit Falten).
// swell_lift() MUSS identisch zu Sea.swell_at() in scripts/world/sea.gd bleiben (Test "raum_kipp-formel").
#include "../wave.gdshaderinc"
#include "../sugar.gdshaderinc"
#include "../swell.gdshaderinc"

uniform vec3 tone : source_color = vec3(0.15, 0.85, 0.8);
uniform vec3 deep : source_color = vec3(0.02, 0.36, 0.6);
uniform vec3 skin : source_color = vec3(1.0, 0.8, 0.34);
uniform vec3 fold : source_color = vec3(1.0, 0.6, 0.2);
uniform float base_y = 0.0;
uniform vec3 bowl = vec3(0.0, 0.0, 1e6); // Mitte (x, z) und Radius der Schüssel
uniform vec4 front = vec4(0.0, 0.0, 999.0, 0.0); // x, z, Radius, neuer Zustand (1 = fest)
uniform float aim = 0.0; // 0..1, während der Spieler zielt
varying vec3 at;
varying float lift;

float state(vec2 p) {
	float inside = smoothstep(front.z, front.z - 1.5, distance(p, front.xy));
	return mix(1.0 - front.w, front.w, inside);
}

float rise(vec2 p) {
	float s = state(p);
	float live = wave_lift(p, base_y);
	float wet = live * 0.6 + 0.07 * sin(p.x * 0.7 + wave_time * 1.3) + 0.06 * sin(p.y * 0.9 - wave_time * 1.1 + p.x * 0.3);
	return swell_lift(p) + mix(wet, live + wave_idle(p), s);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = rise(w.xz);
	float e = 0.15;
	NORMAL = normalize(vec3(h - rise(w.xz + vec2(e, 0.0)), e, h - rise(w.xz + vec2(0.0, e))));
	VERTEX.y += h;
	lift = h;
	at = w + vec3(0.0, h, 0.0);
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
