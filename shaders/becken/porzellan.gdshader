shader_type spatial;
render_mode cull_disabled;
// Glasiertes Porzellan mit Zwiebelmuster in Kobaltblau und Goldrand; am Boden der Schüssel liegt Zuckersand.
#include "wasser.gdshaderinc"
#include "../sugar.gdshaderinc"
uniform sampler2D t_onion : filter_linear_mipmap_anisotropic, repeat_enable; // Abstand: R Linien, G Flächen
uniform sampler2D t_skin : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 counts = vec2(100.0, 20.0); // Musterkacheln rundum: innen, außen
uniform vec2 bands = vec2(7.0, 26.0); // Höhe des Musterbandes
uniform float level = 0.0;
uniform float rod = 0.0; // 1 = Säule
varying vec3 at;
varying vec3 up_n;
varying float own_y;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own_y = VERTEX.y;
	up_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float s = UV.y; // Meter vom Rand, innen negativ
	bool inner = s < 0.0;
	float band = inner ? bands.x : bands.y;
	float v = (abs(s) - band * (inner ? 0.2 : 0.16)) / band;
	vec2 uv = vec2(UV.x * (inner ? counts.x : counts.y), v);
	bool under = !inner && rod < 0.5 && s > band * 1.55;
	if (under) { // zweiter Kranz auf der Unterseite
		v = (s - band * 1.8) / (band * 1.4);
		uv = vec2(UV.x * floor(counts.y * 0.6), v);
	}
	if (rod > 0.5) { // Säule: jedes dritte Feld bemalt
		float field = -own_y / 25.0;
		v = mod(floor(field), 3.0) < 0.5 ? fract(field) : -1.0;
		uv = vec2(UV.x * 5.0, fract(field));
	}
	vec2 d = textureGrad(t_onion, uv, dFdx(uv), dFdy(uv)).rg;
	float w = max(max(fwidth(d.x), fwidth(d.y)), 0.02);
	float on = step(0.0, v) * step(v, 1.0) * (1.0 - smoothstep(0.02, 0.2, COLOR.g) * (1.0 - rod));
	float line = smoothstep(0.5 - w, 0.5 + w, d.x) * on;
	float leaf = smoothstep(0.5 - w, 0.5 + w, d.y) * on;
	float core = smoothstep(0.55, 0.8, d.y) * on;
	vec3 col = vec3(0.97, 0.975, 0.99);
	float wash = 0.75 + 0.25 * sin(uv.x * 40.0 + d.y * 9.0);
	col = mix(col, mix(vec3(0.05, 0.13, 0.52), vec3(0.2, 0.36, 0.8), core) * wash, leaf);
	col = mix(col, vec3(0.03, 0.08, 0.4), line);
	float tiny = smoothstep(0.05, 0.22, max(fwidth(uv.x), fwidth(uv.y))); // weit weg nur noch der Farbton
	col = mix(col, vec3(0.62, 0.7, 0.9) * on + col * (1.0 - on), tiny * 0.8);
	float sand = COLOR.r;
	if (rod > 0.5) { sand = 0.0; }
	float unit = bands.x / 7.0;
	float gold = rod > 0.5 ? smoothstep(0.05, 0.03, abs(v - 0.5) < 0.6 ? min(abs(v), abs(v - 1.0)) : 1.0) : smoothstep(1.0, 0.9, abs(s - 0.4 * unit) / (0.95 * unit));
	gold = max(gold, rod > 0.5 ? 0.0 : smoothstep(0.16 * unit, 0.1 * unit, min(abs(abs(s) - band * 0.17), inner ? 99.0 : abs(s - band * 1.5) * 0.4)));
	float far = length(VERTEX);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n = normalize(up_n);
	float rough = 0.07;
	if (sand > 0.0) {
		vec4 a = texture(t_skin, at.xz / 23.0);
		vec4 b = texture(t_skin, at.zx / 71.0);
		vec3 grain = mix(vec3(0.98, 0.76, 0.6), vec3(1.0, 0.9, 0.76), clamp(a.b * 0.7 + b.b * 0.5, 0.0, 1.0));
		col = mix(col, grain, sand);
		vec2 tilt = ((a.rg - 0.5) * 0.35 + (b.rg - 0.5) * 0.3) * sand * smoothstep(160.0, 20.0, far);
		n = normalize(n - vec3(tilt.x, 0.0, tilt.y));
		rough = mix(rough, 0.9, smoothstep(0.0, 0.25, sand));
	}
	col = mix(col, vec3(1.0, 0.66, 0.2), gold);
	NORMAL = normalize((VIEW_MATRIX * vec4(n * (FRONT_FACING ? 1.0 : 1.0), 0.0)).xyz);
	if (dot(NORMAL, VIEW) < 0.0 && rod > 0.5) { NORMAL = -NORMAL; }
	ALBEDO = col;
	METALLIC = gold;
	ROUGHNESS = mix(rough, 0.24, gold);
	SPECULAR = 0.5 * exp(-max(wasser_hoehe - at.y, 0.0) * wasser_klar * 0.12);
	float under_w = max(wasser_hoehe - at.y, 0.0) * wasser_klar;
	ALBEDO *= exp(-under_w * vec3(0.055, 0.012, 0.01)); // Wasser schluckt Rot
	float high = at.y - level;
	EMISSION = ALBEDO * (kaustik(at, n) * mix(0.9, 1.9, sand) + abglanz.rgb * 0.45 * exp(-max(high, 0.0) * 0.12) * step(-1.0, high) * (1.0 - gold)) + sugar(at, wv, far) * sand * 0.4;
}
