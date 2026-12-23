shader_type spatial;
render_mode cull_disabled;
// Karamellfaden entlang z = 0..1; eine Welle läuft als Beule hindurch.
uniform float meters = 5.0;
uniform float wave = -1.0; // Lage der Beule 0..1, negativ = keine
uniform float gold = 0.0;
uniform float slack = 0.0;

void vertex() {
	float z = VERTEX.z;
	float d = (z - wave) * meters;
	float bump = wave < 0.0 ? 0.0 : exp(-d * d * 1.6) * 0.55;
	VERTEX.y += bump * cos(d * 1.9) - slack * z * (1.0 - z) * 4.0;
	VERTEX.xy *= 1.0;
}

void fragment() {
	float stripe = smoothstep(0.35, 0.65, abs(fract(UV.y * meters * 1.2 + UV.x) - 0.5) * 2.0);
	ALBEDO = mix(mix(vec3(0.85, 0.34, 0.02), vec3(1.0, 0.62, 0.12), stripe), vec3(1.0, 0.85, 0.3), gold);
	ROUGHNESS = 0.12;
	EMISSION = vec3(0.35, 0.12, 0.0) + vec3(1.0, 0.7, 0.2) * gold * 1.6;
}
