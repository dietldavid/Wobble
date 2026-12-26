shader_type spatial;
render_mode unshaded, skip_vertex_transform, depth_draw_never, shadows_disabled;
// Die Haut wölbt sich an allem hoch, was aus ihr ragt: sucht im Tiefenbild nach Nachbarn, die die Fläche durchstoßen.
#include "meer.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
global uniform vec3 sonne_richtung;

float hidden(vec3 q, mat4 to_clip, mat4 from_clip) {
	vec4 c = to_clip * vec4(q, 1.0);
	vec2 uv = c.xy / c.w * 0.5 + 0.5;
	if (any(greaterThan(abs(uv - 0.5), vec2(0.498)))) { return 0.0; } // außerhalb des Bilds weiß man nichts
	vec4 v = from_clip * vec4(uv * 2.0 - 1.0, textureLod(depth_tex, uv, 0.0).r, 1.0);
	float ahead = q.z - v.z / v.w; // negativ: davor steht etwas
	return smoothstep(-0.03, -0.09, ahead) * smoothstep(-1.4, -0.7, ahead);
}

void fragment() {
	float far = -VERTEX.z;
	if (far > 34.0 || !FRONT_FACING || state(at.xz) <= 0.5) { discard; }
	vec2 pull = vec2(0.0);
	float near = 0.0;
	for (int i = 0; i < 6; i++) {
		float a = (float(i) + 0.5) / 6.0 * TAU;
		vec2 dir = vec2(cos(a), sin(a));
		float r = (i & 1) == 0 ? 0.13 : 0.3;
		vec3 side = (VIEW_MATRIX * vec4(dir.x * r, 0.0, dir.y * r, 0.0)).xyz;
		side -= NORMAL * dot(side, NORMAL); // entlang der Fläche, sonst verdeckt sich eine Welle selbst
		float h = hidden(VERTEX + side, PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
		pull += dir * h;
		near += h * ((i & 1) == 0 ? 1.4 : 0.8);
	}
	near *= smoothstep(0.55, 0.12, abs(lift)) / 6.6;
	if (near < 0.01) { discard; }
	vec3 n = normalize(vec3(-pull.x, 2.2, -pull.y));
	float lit = dot(n, sonne_richtung) - max(sonne_richtung.y, 0.0) * 0.96;
	float bright = clamp(lit * 1.6, 0.0, 1.0);
	float dark = clamp(-lit * 1.3 + near * 0.35, 0.0, 0.6);
	ALBEDO = mix(vec3(0.62, 0.26, 0.05), vec3(1.0, 0.93, 0.74), step(dark, bright));
	ALPHA = max(bright, dark) * smoothstep(0.0, 0.35, near) * smoothstep(34.0, 22.0, far);
}
