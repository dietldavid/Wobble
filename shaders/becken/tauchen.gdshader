shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;
// Vollbild unter Wasser: der Nebel wird nach oben heller, Lichtstrahlen fallen von der Oberfläche, und beim
// Durchtauchen läuft die Wasserlinie quer durchs Bild.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D t_water : filter_linear_mipmap, repeat_enable;
uniform vec3 tone : source_color;
uniform vec3 h_sun : source_color;
uniform vec3 h_dir;
uniform float light = 1.0;
uniform float rays = 1.0;
uniform vec4 fog_deep;
uniform vec2 fog_range = vec2(6.0, 120.0);
uniform vec4 plane; // Pegel an der Kamera, Gefälle x und z, 1 = Nebel ganz hier rechnen
uniform float inside = 0.0; // Kamera steckt im festen Pudding
uniform float wave_time = 0.0;
uniform int steps = 9;
const float LENS = 0.5;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float surface_at(vec3 p, vec3 eye) {
	vec2 d = p.xz - eye.xz;
	return plane.x + dot(d, plane.yz) + 0.022 * (sin(d.x * 9.0 + wave_time * 5.0) + sin(d.y * 11.0 - wave_time * 4.0));
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_tex, SCREEN_UV, 0.0).r, 1.0);
	float dist = min(length(q.xyz / q.w), 4000.0);
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 0.5, 1.0);
	vec3 view = normalize(v.xyz / v.w);
	vec3 dir = normalize((INV_VIEW_MATRIX * vec4(view, 0.0)).xyz);
	vec3 add = vec3(0.0);
	float cover = 0.0;
	if (inside > 0.5) {
		cover = 1.0 - exp(-dist * 0.5);
		add = vec3(0.95, 0.5, 0.1) * (0.5 + 0.4 * smoothstep(-0.6, 1.0, dir.y)) * cover;
	} else {
		vec3 lens = eye + dir * LENS / max(-view.z, 0.2);
		float above = lens.y - surface_at(lens, eye); // so hoch liegt dieser Bildpunkt über der Wasserlinie
		float wet = plane.w > 0.5 ? smoothstep(0.004, -0.004, above) : 1.0;
		if (wet > 0.0) {
			if (dir.y > 0.01) { dist = min(dist, max(plane.x - eye.y, 0.0) / dir.y + 0.5); }
			float fog = pow(smoothstep(fog_range.x, fog_range.y, dist), 0.8);
			vec3 glow = tone * light * pow(smoothstep(-0.55, 1.0, dir.y), 1.7) * 0.55;
			add = glow * fog + tone * light * 0.05 * (1.0 - exp(-dist * 0.12));
			if (plane.w > 0.5) {
				add += fog_deep.rgb * fog;
				cover = fog;
			}
			if (steps > 0) {
				float reach = min(dist, 46.0);
				float step_len = reach / float(steps);
				float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
				vec2 slant = h_dir.xz / max(h_dir.y, 0.35);
				float sum = 0.0;
				for (int i = 0; i < steps; i++) {
					float s = (float(i) + jitter) * step_len;
					vec3 p = eye + dir * s;
					float below = plane.x - p.y;
					vec2 u = p.xz + slant * below;
					float a = textureLod(t_water, u / 43.0 + vec2(wave_time * 0.006, 0.0), 3.0).a;
					float b = textureLod(t_water, u.yx / 27.0 - vec2(wave_time * 0.009, 0.0), 3.0).a;
					sum += smoothstep(0.14, 0.55, a * b * 1.6) * exp(-below * 0.035 - s * 0.03) * smoothstep(0.0, 1.0, below);
				}
				float ahead = 0.35 + 0.9 * pow(max(dot(dir, normalize(vec3(h_dir.x, h_dir.y * 0.7, h_dir.z))), 0.0), 3.0);
				add += mix(h_sun, tone, 0.35) * sum * step_len * 0.045 * ahead * rays * light;
			}
		}
		add *= wet;
		cover *= wet;
		if (plane.w > 0.5) { // Wasserlinie: dunkler Bogen, darüber ein heller Rand
			float line = exp(-pow((above + 0.012) * 60.0, 2.0));
			float shine = exp(-pow((above - 0.012) * 90.0, 2.0));
			cover = max(cover, max(line * 0.72, shine * 0.55));
			add = mix(add, tone * light * 0.35, line * 0.72) + vec3(0.9, 1.0, 0.95) * shine * 0.6 * light;
		}
	}
	ALBEDO = add;
	ALPHA = cover;
}
