shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, depth_draw_opaque, shadows_disabled;
// Seiten eines Wasserkörpers in einem Zimmer: Limonade oder angeschnittener Pudding.
#include "meer.gdshaderinc"
#include "meer_kippen.gdshaderinc"
#include "meer_limonade.gdshaderinc"
uniform sampler2D t_cream : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 skin : source_color = vec3(1.0, 0.72, 0.22);
uniform vec3 milk : source_color = vec3(1.0, 0.93, 0.8);

void fragment() {
	float down = max(base_y + surface_height(at.xz, state(at.xz)) - at.y, 0.0); // ab der echten Oberfläche, auch in einer Woge
	vec2 side = vec2(at.x + at.z, at.y);
	if (state(at.xz) > 0.5) { // Schnitt durch den Pudding: Schichten und Sahneadern
		float vein = smoothstep(0.32, 0.6, texture(t_cream, side / vec2(19.0, 11.0)).r);
		float bubbles = texture(t_skin2, side / 4.0).a;
		vec3 col = mix(skin * 0.86, milk, vein * 0.8);
		col *= mix(1.0, 0.62, smoothstep(0.0, 6.0, down)) * (0.55 + 0.45 * light);
		ALBEDO = col + bubbles * 0.18 + milk * 0.25 * exp(-down * 9.0);
	} else {
		vec2 bend = (texture(t_water, side / 7.0 + wave_time * 0.02).rg - 0.5) * 0.03;
		vec3 behind_col = textureLod(screen_tex, SCREEN_UV + bend, 0.0).rgb;
		vec3 col = bottle(behind_col, 5.0 + down * 0.7, 10.0);
		float ray = texture(t_water, vec2(side.x / 13.0 + side.y * 0.02, wave_time * 0.01)).a;
		ALBEDO = col + tone * ray * 0.4 * exp(-down * 0.3) * light + vec3(0.8, 1.0, 0.95) * exp(-down * 14.0) * 0.5;
	}
	ALPHA = 1.0;
}
