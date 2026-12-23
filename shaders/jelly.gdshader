shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "surface.gdshaderinc"
#include "sugar.gdshaderinc"

float bubbles(vec3 p) {
	vec3 c = floor(p);
	vec3 f = fract(p) - 0.5;
	float r = sugar_hash(c);
	vec3 o = (vec3(sugar_hash(c + 3.1), sugar_hash(c + 7.7), sugar_hash(c + 5.3)) - 0.5) * 0.45;
	float d = length(f - o);
	float s = 0.07 + 0.17 * r;
	vec3 hl = f - o + vec3(s, -s, s) * 0.35;
	return step(0.62, r) * (smoothstep(s, s - 0.04, d) * 0.25 + smoothstep(0.045, 0.0, abs(d - s)) * 0.5 + smoothstep(s * 0.3, 0.0, length(hl)) * 0.8);
}

void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 ray = refract(-wv, wn, 0.72);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - facing, 3.0);
	float dist = length(VERTEX);

	// Luftblasen in mehreren Tiefen: man sieht ins Gelee hinein.
	float b = 0.0;
	float near_fade = smoothstep(34.0, 10.0, dist);
	if (near_fade > 0.0) {
		for (int i = 1; i <= 4; i++) {
			float depth = float(i) * 0.5;
			b += bubbles((wpos + ray * depth - vec3(0.0, wave_time * 0.1, 0.0)) * 1.15) * exp(-depth * 0.7);
		}
	}
	// Dicke: am Rand und an Kämmen scheint das Licht durch, in Tälern ist es satt und dunkel.
	float thin = clamp(rim * 0.55 + lift * 0.45, -0.5, 1.0);
	float cloudy = 0.5 + 0.5 * sin(wpos.x * 0.21 + sin(wpos.z * 0.17) * 2.0) * sin(wpos.z * 0.19 + 1.7);
	vec3 col = mix(color_deep, color_top, clamp(0.62 + thin * 0.5 + cloudy * 0.16 - (1.0 - facing) * 0.1, 0.0, 1.0));
	vec3 glow = apply_crest(col, wn.y);
	ALBEDO = col;
	ROUGHNESS = 0.12;
	SPECULAR = 0.45;
	CLEARCOAT = 0.6;
	CLEARCOAT_ROUGHNESS = 0.05;
	SSS_STRENGTH = 0.3;
	BACKLIGHT = color_top * (0.25 + max(thin, 0.0) * 0.5);
	EMISSION = color_top * (fres * 0.12 + b * near_fade * 0.42 + max(thin, 0.0) * 0.16)
			+ vec3(1.0, 0.96, 0.9) * sugar(wpos, wv, dist) * 0.9 + glow;
}
