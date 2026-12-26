shader_type spatial;
render_mode blend_mix, cull_disabled, skip_vertex_transform, depth_draw_opaque, specular_disabled; // sonst steht die Sonne als greller Fleck im Bild
// Das Meer, solange es flüssig ist: klar und glänzend. In Löchern der festen Haut sieht man es auch.
#include "meer.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

void fragment() {
	if (is_dry(at.xz) || state(at.xz) > 0.5 && hole_gap(at.xz) > 0.0) { discard; }
	float edge = abs(distance(at.xz, front.xy) - front.z);
	float line = smoothstep(1.6, 0.0, edge) * step(front.z, 200.0);

	float net = smoothstep(0.14, 0.0, cream_net(at.xz, wave_time));
	float z = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float thick = max(-v.z / v.w + VERTEX.z, 0.0);
	float shore = FRONT_FACING ? smoothstep(0.9, 0.1, thick) : 0.0;
	float froth = clamp(smoothstep(1.4, 2.8, lift) * (0.5 + 0.5 * soft_noise(at.xz * 3.0 + wave_time)) + shore, 0.0, 1.0);
	vec3 wet = mix(tone, deep, clamp(thick / 22.0, 0.0, 0.8));
	wet = mix(wet, vec3(1.0), max(net * 0.35, froth * 0.9));
	float wet_a = FRONT_FACING ? clamp(0.42 + thick * 0.035 + froth, 0.0, 0.93) : 0.45 + net * 0.35;
	vec3 wet_e = FRONT_FACING ? tone * net * 0.12 : mix(tone, vec3(1.0), 0.45) * (0.45 + net * 0.7);

	float bands = smoothstep(0.1, 0.0, abs(fract(lift * 1.25 + 0.5) - 0.5)) * smoothstep(0.25, 0.7, abs(lift));
	ALBEDO = wet;
	ALPHA = wet_a;
	EMISSION = wet_e + vec3(1.0, 0.9, 0.5) * bands * aim * 1.6 + vec3(1.0, 0.95, 0.8) * line * 1.8;
	ROUGHNESS = 0.06;
	SPECULAR = 0.65;
}
