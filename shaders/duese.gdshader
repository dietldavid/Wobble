shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Strahl aus einer Spritztülle: oben hell, unten rosa auslaufend. UV.y = 0 an der Düse.
uniform float kraft = 0.0; // 0..1
varying float weg;

void vertex() {
	weg = UV.y;
	float t = TIME * 34.0;
	float breit = 1.0 + 0.16 * sin(t + weg * 9.0) * weg;
	VERTEX.xz *= breit;
	VERTEX.xz += vec2(sin(t * 0.7 + weg * 5.0), cos(t * 0.9 + weg * 6.0)) * 0.03 * weg;
	VERTEX.y *= kraft * (0.92 + 0.08 * sin(t * 1.3));
}

void fragment() {
	float rand = clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	vec3 ton = mix(vec3(1.0, 0.95, 0.75), vec3(1.0, 0.42, 0.62), smoothstep(0.05, 0.75, weg));
	ALBEDO = ton * 1.5;
	ALPHA = pow(1.0 - weg, 1.4) * rand * smoothstep(0.0, 0.25, kraft) * 0.85;
}
