shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

uniform float power = 1.0;

void fragment() {
	float up = 1.0 - UV.y;
	float edge = pow(abs(dot(NORMAL, VIEW)), 1.5);
	float ray = 0.7 + 0.3 * sin(UV.x * 40.0 + TIME * 1.5);
	ALBEDO = vec3(1.0, 0.8, 0.4) * edge * ray * smoothstep(0.0, 0.1, UV.y) * (0.25 + 0.4 * UV.y) * smoothstep(1.0, 0.0, up) * 0.6 * power;
}
