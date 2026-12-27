shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled;
// Reißendes Wasser auf einem eigenen Netz. UV in Metern: x quer, y in Fließrichtung.
uniform vec3 tone : source_color = vec3(0.15, 0.85, 0.8);
uniform vec3 deep : source_color = vec3(0.02, 0.36, 0.6);
uniform vec4 front = vec4(0.0, 0.0, 99999.0, 0.0);
uniform float since = 99.0;
uniform float aim = 0.0;
uniform float wave_time = 0.0;
uniform float flow = 8.0; // m/s
uniform float wide = 0.0; // halbe Breite, 0 = kein Uferschaum
varying vec3 at;
uniform vec4 pool[2]; // x, z, Radius, Pegel der Schüsseln: darin liegt das Band unter der Oberfläche
uniform float milky = 0.0; // 1 = weißer, ferner Wasserfall
#include "meer_kippen.gdshaderinc"
#include "meer_limonade.gdshaderinc"

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(NORMAL);
}

float state(vec2 p) {
	return mix(1.0 - front.w, front.w, smoothstep(front.z, front.z - 1.5, distance(p, front.xy)));
}

void fragment() {
	if (state(at.xz) > 0.5 || -VERTEX.z < 0.4) { discard; }
	for (int i = 0; i < 2; i++) { // im Meer gilt dessen Oberfläche
		if (distance(at.xz, pool[i].xy) < pool[i].z - 0.3 && at.y < pool[i].w - 0.03 && CAMERA_POSITION_WORLD.y > pool[i].w) { discard; }
	}
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (n.y < 0.0) { n = -n; }
	float far_y = mix(1.0, 7.0, milky);
	vec2 w = vec2(UV.x, UV.y - wave_time * flow);
	// zwei Lagen, unterschiedlich schnell; Schaum zieht sich in Fließrichtung lang
	vec4 a = texture(t_water, vec2(w.x / 5.0, w.y / (19.0 * far_y)));
	vec4 b = texture(t_water, vec2(UV.x / 3.1 + 0.4, (UV.y - wave_time * flow * 1.35) / (13.0 * far_y)));
	vec2 slope = (a.rg - 0.5) * 0.7 + (b.rg - 0.5) * 0.5;
	float bank = wide > 0.0 ? smoothstep(1.3, 0.0, wide - abs(UV.x) + (a.b - 0.5) * 1.1) : 0.0;
	float steep = smoothstep(0.98, 0.6, n.y);
	float streak = smoothstep(0.45, 0.85, a.a * 0.75 + b.a * 0.65 + steep * 0.45);
	float foam = clamp(streak * (0.7 + b.b * 0.5) + bank * 1.1 + milky * (0.35 + 0.5 * a.a), 0.0, 1.2);
	n = normalize(n - vec3(slope.x, 0.0, slope.y) * n.y);
	vec3 col = FRONT_FACING
		? lemonade_top(n, v, VERTEX, SCREEN_UV, INV_PROJECTION_MATRIX, VIEW_MATRIX, foam, 0.7, vec2(w.x, w.y * 0.45), 0.0)
		: lemonade_below(n, v, VERTEX, SCREEN_UV, INV_PROJECTION_MATRIX, VIEW_MATRIX, w * vec2(2.6, 1.7), 0.0) + vec3(0.8, 0.9, 0.85) * foam * 0.22 * light + vec3(0.0, 0.07, 0.1) * light; // die Kamera ist nur einen Meter darunter, darum ein feineres Netz als im Meer
	col = mix(col, mix(tone * 0.5 + 0.5, vec3(1.0), smoothstep(0.1, 0.8, a.a * 0.6 + b.a * 0.6)) * (0.35 + 0.65 * light), milky * 0.92);
	float s = behind(at.xz);
	if (front.w > 0.5) { col += vec3(1.0, 0.72, 0.25) * cracks(UV, smoothstep(-24.0, -1.0, s)) * step(front.z, 3000.0); }
	ALBEDO = col + vec3(1.0, 0.7, 0.26) * seam_glow(at.xz) * 2.4;
	ALPHA = 1.0;
}
