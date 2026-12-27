shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never;
// Monokelglas des Barons: fast klar, heller Rand, zwei schräge Glanzstreifen, die beim Bewegen wandern.

varying vec2 ort;

void vertex() {
	ort = VERTEX.xz;
}

void fragment() {
	float rand = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float quer = dot(ort, vec2(0.76, 0.65)) + dot(VIEW.xy, vec2(0.9, 0.6)) + 0.45;
	float streif = smoothstep(0.17, 0.14, abs(quer)) + smoothstep(0.05, 0.03, abs(quer - 0.3));
	ALBEDO = vec3(0.9, 0.97, 1.0);
	ALPHA = clamp(0.03 + rand * 0.4 + streif * 0.32, 0.0, 0.8);
}
