shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Sichtbare Luft: aufsteigende Schlieren auf einem Rohr.
uniform vec3 tone : source_color = vec3(0.8, 0.95, 1.0);
uniform float power = 1.0;

void fragment() {
	float a = UV.x * 40.0;
	float rise = UV.y * 2.2 + TIME * 1.6;
	float line = sin(a + sin(rise * 2.0) * 1.2) * 0.5 + 0.5;
	line = pow(line, 6.0) * (0.5 + 0.5 * sin(rise * 6.0 + floor(a / 6.28) * 2.1));
	float fade = smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.8, UV.y);
	ALBEDO = tone;
	ALPHA = clamp(line * 0.55 + 0.06, 0.0, 1.0) * fade * power;
}
