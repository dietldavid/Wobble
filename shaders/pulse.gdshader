shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color = vec3(0.7, 1.0, 1.0);
uniform float power = 1.0;

void fragment() {
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	ALBEDO = tone;
	ALPHA = (edge * 0.75 + 0.03) * power;
}
