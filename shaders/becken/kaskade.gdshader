shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_schlick_ggx;
// Kleiner Limonadenfall. UV.x quer, UV.y in Metern ab der Quelle. Beim Festwerden stockt er zu Pudding.
#include "wasser.gdshaderinc"
uniform sampler2D rausch : repeat_enable, filter_linear_mipmap;
uniform float lang = 6.0; // bis zum Fuß
uniform bool eben = false; // Wasserspiegel statt Fall: UV = Ort in Metern, Mitte 0
uniform float radius = 2.0;

void fragment() {
	float t = wasser_zeit * wasser_klar;
	vec3 tief = vec3(0.05, 0.62, 0.72);
	vec3 hell = vec3(0.55, 0.98, 0.95);
	vec3 pudding = vec3(1.0, 0.72, 0.25);
	float schaum;
	float deck;
	if (eben) {
		float r = length(UV) / radius;
		vec2 q = UV * 0.32;
		float a = texture(rausch, q + vec2(t * 0.03, t * 0.021)).r;
		float b = texture(rausch, q * 1.7 - vec2(t * 0.027, -t * 0.035)).r;
		float netz = smoothstep(0.08, 0.0, abs(a - b));
		schaum = smoothstep(0.86, 0.98, r + 0.12 * (a - 0.5)) * 0.8 + netz * 0.45;
		deck = 0.86;
	} else {
		float a = texture(rausch, vec2(UV.x * 0.55, UV.y * 0.05 - t * 0.42)).r;
		float b = texture(rausch, vec2(UV.x * 1.3 + 0.3, UV.y * 0.09 - t * 0.63)).r;
		float faden = smoothstep(0.35, 0.75, a * 0.6 + b * 0.5);
		float rand = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
		float fuss = smoothstep(lang - 1.6, lang, UV.y);
		schaum = clamp(faden * 0.75 + fuss * 0.9 + (1.0 - rand) * 0.5, 0.0, 1.0);
		deck = smoothstep(0.0, 0.12, UV.x + (b - 0.5) * 0.12) * smoothstep(1.0, 0.88, UV.x + (a - 0.5) * 0.12);
		deck *= mix(0.62, 0.97, schaum);
	}
	vec3 nass = mix(mix(tief, hell, 0.35 + 0.4 * schaum), vec3(1.0), schaum * 0.8);
	vec3 fest = mix(pudding, vec3(1.0, 0.93, 0.8), schaum * 0.7);
	ALBEDO = mix(fest, nass, wasser_klar);
	EMISSION = ALBEDO * 0.22 * wasser_klar;
	ROUGHNESS = mix(0.32, 0.12, wasser_klar);
	SPECULAR = 0.6;
	ALPHA = mix(eben ? 1.0 : smoothstep(0.0, 0.05, deck), deck, wasser_klar);
}
