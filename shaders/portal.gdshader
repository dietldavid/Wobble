shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 tone : source_color = vec3(1.0);
uniform float open = 1.0;

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.5)) * vec2(3.0, -3.4);
	vec2 q = vec2(p.x, max(p.y - 0.2, 0.0));
	if (length(q) > 1.45) discard;
	vec2 c = p - vec2(0.0, 0.1);
	float r = length(c);
	float a = atan(c.y, c.x);
	float s = sin(a * 3.0 + r * 5.0 - TIME * 3.0 * open);
	vec3 col = mix(tone * 0.55, mix(tone, vec3(1.0), 0.65), smoothstep(-0.2, 0.2, s));
	col = mix(vec3(0.16, 0.08, 0.14) + 0.05 * step(0.0, s), col + (1.0 - smoothstep(0.0, 0.9, r)) * 0.6, open);
	ALBEDO = col;
}
