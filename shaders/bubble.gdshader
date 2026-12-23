shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
uniform vec3 tone : source_color = vec3(1.0);

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	vec3 film = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + edge * 7.0 + TIME * 0.6);
	ALBEDO = mix(tone, film, 0.35);
	ALPHA = 0.1 + edge * 0.75;
	ROUGHNESS = 0.03;
	SPECULAR = 0.8;
	EMISSION = tone * edge * 0.4;
}
