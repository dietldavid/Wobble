shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;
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
varying vec3 along;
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
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (n.y < 0.0) { n = -n; }
	vec2 w = vec2(UV.x, UV.y - wave_time * flow);
	// zwei Lagen, unterschiedlich schnell; Schaum zieht sich in Fließrichtung lang
	vec4 a = texture(t_water, vec2(w.x / 5.0, w.y / 19.0));
	vec4 b = texture(t_water, vec2(UV.x / 3.1 + 0.4, (UV.y - wave_time * flow * 1.35) / 13.0));
	vec2 slope = (a.rg - 0.5) * 0.7 + (b.rg - 0.5) * 0.5;
	float bank = wide > 0.0 ? smoothstep(1.7, 0.1, wide - abs(UV.x) + (a.b - 0.5) * 1.1) : 0.0;
	float steep = smoothstep(0.98, 0.6, n.y);
	float streak = smoothstep(0.62, 0.95, a.a * 0.7 + b.a * 0.6 + steep * 0.45);
	float foam = clamp(streak * (0.7 + b.b * 0.5) + bank * 1.1, 0.0, 1.2);
	n = normalize(n - vec3(slope.x, 0.0, slope.y) * n.y);
	vec3 col = FRONT_FACING
		? lemonade_top(n, v, VERTEX, SCREEN_UV, INV_PROJECTION_MATRIX, VIEW_MATRIX, foam, 0.7, vec2(w.x, w.y * 0.45), 0.0)
		: lemonade_below(n, v, VERTEX, SCREEN_UV, INV_PROJECTION_MATRIX, VIEW_MATRIX, w, 0.0) + vec3(0.8, 0.9, 0.85) * foam * 0.45 * light;
	float s = behind(at.xz);
	if (front.w > 0.5) { col += vec3(1.0, 0.72, 0.25) * cracks(UV, smoothstep(-24.0, -1.0, s)) * step(front.z, 3000.0); }
	ALBEDO = col + vec3(1.0, 0.82, 0.45) * seam_glow(at.xz) * 2.4;
	ALPHA = 1.0;
}
