shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, depth_draw_opaque, shadows_disabled;
// Das Meer, solange es flüssig ist: klare Limonade. In Löchern der festen Haut sieht man es auch.
#include "meer.gdshaderinc"
#include "meer_kippen.gdshaderinc"
#include "meer_limonade.gdshaderinc"

void fragment() {
	vec2 p = at.xz;
	float s_now = state(p);
	if (is_dry(p) || s_now > 0.5 && hole_gap(p) > 0.0 || -VERTEX.z < 0.55 || !FRONT_FACING && eye_over > 0.5) { discard; } // ganz nah zeichnet tauchen.gdshader die Wasserlinie
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (n.y < 0.0) { n = -n; }
	float far = length(VERTEX);
	float s = behind(p);
	float t = wave_time;
	float zone = aim_zone(p);
	float wild = front.w < 0.5 ? exp(-max(s, 0.0) / 55.0) * step(front.z, 3000.0) : 0.0; // eben geschmolzen: es sprudelt
	vec2 slope = ripple(p, t, far) * mix(1.0, 0.25, zone) * (1.0 + wild * 1.5);
	vec3 col;
	if (FRONT_FACING) {
		n = normalize(n - vec3(slope.x, 0.0, slope.y) );
		float foam = smoothstep(1.2, 2.8, lift) * 0.9 + smoothstep(0.35, 0.8, texture(t_water, p / 61.0 + t * 0.004).a) * 0.16;
		foam += wild * smoothstep(0.42, 0.75, texture(t_water, p / 26.0 + t * 0.03).a) * 0.9;
		col = lemonade_top(n, v, VERTEX, SCREEN_UV, INV_PROJECTION_MATRIX, VIEW_MATRIX, foam, 1.0, p, t);
		float fizz = texture(t_skin2, p / 3.6 + vec2(t * 0.012, 0.0)).a * smoothstep(0.62, 0.95, texture(t_water, p / 23.0 + vec2(0.0, t * 0.013)).a + 0.25 * sin(t * 1.7 + p.x * 0.8 + p.y * 1.3));
		col += vec3(1.0, 1.0, 0.85) * fizz * 0.3 * light * smoothstep(24.0, 5.0, far); // Bläschen kommen oben an
		col += vec3(1.0, 0.98, 0.85) * light * wild * (texture(t_skin2, p / 2.7 + vec2(0.0, t * 0.3)).a * 0.35 + texture(t_skin2, p.yx / 5.3 - vec2(t * 0.2, 0.0)).a * 0.4); // es sprudelt
		col += vec3(1.0, 0.6, 0.15) * wild * wild * 0.25;
		vec3 crest = wave_crest(p, base_y);
		col = mix(col, vec3(1.0, 0.2, 0.4), crest.x * 0.6);
		col = mix(col, vec3(0.4, 0.12, 1.0), crest.y * 0.6);
	} else {
		n = normalize(n - vec3(slope.x, 0.0, slope.y) * 0.9);
		col = lemonade_below(n, v, VERTEX, SCREEN_UV, INV_PROJECTION_MATRIX, VIEW_MATRIX, p, t);
		col += vec3(1.0, 0.95, 0.7) * wild * texture(t_skin2, p / 5.0).a * 0.8;
	}
	// Zielen: Karamellfäden ziehen an. Festwerden: Fäden eilen der Grenze voraus.
	float threads = cracks(p + 3.0, zone * 0.85);
	if (front.w > 0.5) { threads = max(threads, cracks(p + 3.0, smoothstep(-24.0, -1.0, s)) * step(front.z, 3000.0)); }
	col += vec3(1.0, 0.5, 0.08) * zone * 0.16 * light;
	float bands = smoothstep(0.1, 0.0, abs(fract(lift * 1.25 + 0.5) - 0.5)) * smoothstep(0.25, 0.7, abs(lift)) * aim;
	col += vec3(1.0, 0.72, 0.25) * (threads * 0.9 + aim_ring(p) + bands * 0.9) + vec3(1.0, 0.7, 0.26) * seam_glow(p) * 2.2;
	ALBEDO = col;
	ALPHA = 1.0;
}
