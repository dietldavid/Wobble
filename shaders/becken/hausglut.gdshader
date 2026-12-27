shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never, fog_disabled;
// Warmes Licht im Eingang der Konditorei: außen Bernstein, in der Mitte fast weiß, davor wandern weiche Strahlen.
uniform float kraft = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0; // -1 … 1 im Türrahmen, y nach unten
	float mitte = 1.0 - smoothstep(0.0, 1.35, length(p * vec2(0.85, 0.75) + vec2(0.0, -0.12)));
	float strahl = 0.5 + 0.5 * sin(p.x * 7.0 + p.y * 1.6 + sin(TIME * 0.4) * 1.5) * sin(p.x * 11.0 - p.y * 0.8 - TIME * 0.35);
	vec3 col = mix(vec3(1.0, 0.36, 0.1), vec3(1.0, 0.72, 0.32), smoothstep(0.0, 0.5, mitte));
	col = mix(col, vec3(1.0, 0.93, 0.74), smoothstep(0.4, 0.95, mitte));
	ALBEDO = col * (1.05 + 0.55 * mitte + 0.22 * strahl * mitte) * kraft;
	ALPHA = clamp(0.72 + 0.28 * mitte + 0.08 * strahl, 0.0, 1.0);
}
