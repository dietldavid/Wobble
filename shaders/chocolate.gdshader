shader_type spatial;
// Das Meer: Schokolade, Vanille oder Sirup, je nach Level.
uniform vec3 deep : source_color = vec3(0.2, 0.07, 0.03);
uniform vec3 light : source_color = vec3(0.5, 0.24, 0.12);
uniform vec3 cream : source_color = vec3(0.95, 0.8, 0.62);
uniform vec3 horizon : source_color = vec3(1.0, 0.8, 0.75);
uniform vec3 feet = vec3(0.0, -999.0, 0.0);
uniform float flow = 1.0;

varying vec3 wpos;

float swirl(vec2 p, float t) {
	for (int i = 1; i < 4; i++) {
		float f = float(i);
		p += 1.6 / f * vec2(sin(p.y * 0.19 * f + t), cos(p.x * 0.17 * f - t * 0.8));
	}
	return sin(p.x * 0.26 + p.y * 0.14);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * 0.22 * flow;
	float dist = length(VERTEX);
	float e = 0.35;
	float s = swirl(wpos.xz, t);
	vec2 g = vec2(swirl(wpos.xz + vec2(e, 0.0), t), swirl(wpos.xz + vec2(0.0, e), t)) - s;
	// Klecks' Nähe zieht Ringe
	vec2 d = wpos.xz - feet.xz;
	float r = length(d);
	float near = smoothstep(7.0, 0.0, abs(feet.y - wpos.y)) * exp(-r * 0.5);
	g += d / max(r, 0.1) * cos(r * 4.0 - TIME * 7.0) * near * 0.35;
	float fade = smoothstep(190.0, 30.0, dist);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-g.x * 1.3 * fade, 1.0, -g.y * 1.3 * fade)), 0.0)).xyz);
	float ribbon = smoothstep(0.72, 0.8, s) * smoothstep(0.98, 0.9, s) + smoothstep(0.985, 1.0, s) * 0.4;
	vec3 col = mix(deep, light, 0.5 + 0.5 * s);
	col = mix(col, cream, ribbon * 0.7 * smoothstep(150.0, 20.0, dist));
	float far = smoothstep(90.0, 300.0, dist);
	ALBEDO = mix(col, vec3(0.0), far);
	ROUGHNESS = 0.24;
	SPECULAR = 0.28 * (1.0 - far);
	EMISSION = col * 0.1 * (1.0 - far) + horizon * far;
}
