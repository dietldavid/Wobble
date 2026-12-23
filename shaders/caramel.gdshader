shader_type spatial;
// Karamell: zäh, golden, von hinten durchleuchtet.
#include "surface.gdshaderinc"

float strands(vec2 p) {
	float t = wave_time * 0.08;
	p += 0.8 * vec2(sin(p.y * 0.7 + t), sin(p.x * 0.6 - t));
	return 0.5 + 0.5 * sin(p.x * 2.6 + sin(p.y * 0.9) * 2.2);
}

void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float s = strands(wpos.xz);
	float e = 0.1;
	vec3 bump = vec3(s - strands(wpos.xz + vec2(e, 0.0)), 0.0, s - strands(wpos.xz + vec2(0.0, e)));
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump * 0.3 * wn.y, 0.0)).xyz);
	vec3 col = mix(color_deep, color_top, clamp(0.35 + s * 0.35 + rim * 0.4 + lift * 0.4, 0.0, 1.0));
	vec3 glow = apply_crest(col, wn.y);
	ALBEDO = col;
	ROUGHNESS = 0.1;
	SPECULAR = 0.6;
	CLEARCOAT = 0.9;
	CLEARCOAT_ROUGHNESS = 0.03;
	BACKLIGHT = color_top * 0.6;
	EMISSION = color_top * (0.1 + pow(1.0 - facing, 2.0) * 0.35 + rim * 0.2 + s * 0.05) + glow;
}
