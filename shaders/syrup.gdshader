shader_type spatial;
render_mode cull_disabled;
// Fließender Sirup für Rutschen (v = Fließrichtung) und Wasserfälle.
uniform vec3 thick : source_color = vec3(0.75, 0.16, 0.02);
uniform vec3 thin : source_color = vec3(1.0, 0.62, 0.1);
uniform float speed = 1.0;
uniform vec2 repeat = vec2(7.0, 36.0);
uniform float shine = 0.8;
uniform float foam = 0.0; // Schaum am unteren Ende

float flow(vec2 p) {
	p.x += 0.35 * sin(p.y * 0.8) + 0.2 * sin(p.y * 1.9 + 2.0);
	return sin(p.x * 2.4 + sin(p.y * 0.55) * 1.8) * 0.6 + sin(p.x * 5.3 - p.y * 0.4) * 0.3;
}

void fragment() {
	vec2 p = UV * repeat;
	p.y -= TIME * speed * 2.6;
	float e = 0.06;
	float s = flow(p);
	vec2 g = vec2(flow(p + vec2(e, 0.0)), flow(p + vec2(0.0, e))) - s;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(n - (normalize(TANGENT) * g.x + cross(n, normalize(TANGENT)) * g.y) * (0.4 + shine));
	float bubbles = smoothstep(0.55, 0.75, s);
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	vec3 col = mix(thick, thin, clamp(0.45 + s * 0.4 + edge * 0.4, 0.0, 1.0));
	col = mix(col, vec3(1.0, 0.93, 0.8), max(bubbles * 0.25 * shine, foam * smoothstep(0.86, 1.0, UV.y + s * 0.04)));
	ALBEDO = col;
	ROUGHNESS = mix(0.4, 0.08, shine);
	SPECULAR = 0.15 + 0.5 * shine;
	CLEARCOAT = shine;
	CLEARCOAT_ROUGHNESS = 0.03;
	BACKLIGHT = thin * 0.6 * shine;
	EMISSION = col * (0.12 + edge * 0.35 * shine);
}
