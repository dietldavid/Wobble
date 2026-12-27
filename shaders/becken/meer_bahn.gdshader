shader_type spatial;
render_mode cull_disabled;
// Dieselbe Strecke im festen Zustand: glatte Puddingbahn mit Längsrillen. UV in Metern: x quer, y entlang.
uniform vec4 front = vec4(0.0, 0.0, 99999.0, 1.0);
uniform float since = 99.0;
uniform float aim = 0.0;
uniform float wave_time = 0.0;
uniform float flow = 8.0;
uniform float wide = 0.0;
uniform float naht = 0.0; // so viele Meter lang geht das Muster des Meers in das der Bahn über
varying vec3 at;
#include "meer_pudding.gdshaderinc"
#include "meer_kippen.gdshaderinc"

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float state(vec2 p) {
	return mix(1.0 - front.w, front.w, smoothstep(front.z, front.z - 1.5, distance(p, front.xy)));
}

void fragment() {
	if (state(at.xz) <= 0.5) { discard; }
	float far = length(VERTEX);
	Pudding pud = pudding(vec2(UV.x * 1.4, UV.y * 0.3) + 40.0, 0.3, far); // Schlieren in Fahrtrichtung gezogen
	float wob = texture(t_cream, vec2(UV.x / 23.0, UV.y / 90.0)).b * 5.0;
	float groove = cos(UV.x * 4.4 + wob);
	float s = behind(at.xz);
	float fresh = front.w > 0.5 ? exp(-max(s, 0.0) / 24.0) * step(front.z, 3000.0) : 0.0;
	vec3 col = mix(pud.col, fold, clamp(-groove, 0.0, 1.0) * 0.22);
	float edge = wide > 0.0 ? smoothstep(0.9, 0.2, wide - abs(UV.x)) : 0.0;
	col = mix(col, milk, edge * 0.85);
	vec2 slope = vec2(0.0);
	float sea = naht > 0.0 ? smoothstep(naht, naht * 0.65, UV.y) : 0.0;
	if (sea > 0.0) {
		Pudding open = pudding(at.xz, 1.0, far);
		col = mix(col, open.col, sea);
		slope = open.slope * sea;
		pud.gloss = mix(pud.gloss, open.gloss - 0.3, sea);
	}
	col = mix(col, vec3(0.86, 0.33, 0.03), fresh * 0.8);
	vec3 side = normalize(dFdx(VERTEX) * dFdy(UV.y) - dFdy(VERTEX) * dFdx(UV.y) + vec3(1e-6));
	NORMAL = normalize(NORMAL + side * sin(UV.x * 4.4 + wob) * 0.16 * smoothstep(80.0, 20.0, far) * (1.0 - sea) - (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz);
	p_thin = 0.3;
	p_warm = vec3(1.0, 0.6, 0.2);
	p_gloss = clamp(pud.gloss + 0.3, 0.0, 1.0);
	ALBEDO = col;
	float crackle = front.w < 0.5 ? cracks(UV, smoothstep(-26.0, -2.0, s) * 1.1) * step(front.z, 3000.0) : 0.0;
	EMISSION = vec3(1.0, 0.62, 0.12) * crackle * 1.7 + vec3(1.0, 0.68, 0.24) * seam_glow(at.xz) * 2.4;
	if (!FRONT_FACING) { EMISSION += skin * 0.35; }
	ROUGHNESS = 0.18;
	SPECULAR = 0.45;
}
