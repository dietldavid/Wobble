shader_type spatial;

uniform vec3 eye_color : source_color = vec3(0.25, 1.0, 0.85);
uniform float happy = 0.0; // 0 = runde Augen, 1 = lachende Augen

void fragment() {
	// UV der Halbkugel: Augen links/rechts der Mitte (u = 0.5 ist vorne, siehe player.gd).
	vec2 p = (UV - vec2(0.5, 0.5)) * vec2(2.0, 1.0);
	p.x = abs(p.x) - 0.15;
	float blink = 1.0 - 0.92 * smoothstep(0.97, 0.99, sin(TIME * 1.3) * 0.5 + 0.5);
	float round_eye = smoothstep(0.075, 0.06, length(p / vec2(1.0, 1.5 * blink)));
	vec2 q = p + vec2(0.0, -0.03);
	float arc = smoothstep(0.02, 0.01, abs(length(q) - 0.07)) * step(q.y, 0.0);
	float eye = mix(round_eye, arc, happy);
	float led = 0.7 + 0.3 * step(0.25, fract(UV.y * 90.0));
	ALBEDO = vec3(0.01, 0.012, 0.03);
	ROUGHNESS = 0.05;
	CLEARCOAT = 1.0;
	EMISSION = eye_color * eye * led * 2.2;
}
