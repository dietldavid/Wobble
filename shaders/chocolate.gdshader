shader_type spatial;

varying vec3 wpos;

float n(vec2 p) {
	float t = TIME * 0.35;
	p += 0.9 * vec2(sin(p.y * 0.35 + t), cos(p.x * 0.31 - t));
	return sin(p.x * 0.45 + t) * cos(p.y * 0.38 - t * 0.7) + 0.5 * sin(p.x * 0.9 - p.y * 0.7 + t * 1.6);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float e = 0.15;
	float h = n(wpos.xz);
	vec3 wn = normalize(vec3(h - n(wpos.xz + vec2(e, 0.0)), e * 5.0, h - n(wpos.xz + vec2(0.0, e))));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	float cream = smoothstep(0.75, 0.95, sin(h * 3.2 + wpos.x * 0.12));
	ALBEDO = mix(vec3(0.13, 0.045, 0.018), vec3(0.62, 0.36, 0.2), cream * 0.55);
	ROUGHNESS = 0.16;
	CLEARCOAT = 0.6;
}
