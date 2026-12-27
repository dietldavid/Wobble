// Strahl einer Fontäne: glasige Limonade mit aufsteigenden Schlieren; fest eine Säule aus Pudding.
#include "../wave.gdshaderinc"
uniform sampler2D rausch : repeat_enable, filter_linear_mipmap;
instance uniform vec3 tint : source_color = vec3(0.55, 1.0, 0.97);
instance uniform float fest = 0.0;
instance uniform float glow = 0.5;
varying vec3 ort;
varying float hoch; // 0 unten, 1 an der Krone
varying float oben; // Meter bis zur Krone

void vertex() {
	hoch = VERTEX.y;
	float lang = length(MODEL_MATRIX[1].xyz);
	oben = (1.0 - VERTEX.y) * lang;
	float y = VERTEX.y * lang;
	float a = atan(VERTEX.z, VERTEX.x);
	float puls = 0.05 * sin(oben * 1.7 + wave_time * 9.0) + 0.035 * sin(a * 3.0 + oben * 0.9 + wave_time * 5.0);
	VERTEX.xz *= 1.0 + puls * (1.0 - fest);
	ort = vec3(a, y, oben);
}

void fragment() {
	float t = wave_time * (1.0 - fest);
	vec2 q = vec2(ort.x / TAU * 3.0, ort.z * 0.09);
	float a = texture(rausch, q + vec2(0.0, t * 0.55)).r;
	float b = texture(rausch, q * vec2(2.0, 1.6) + vec2(0.4, t * 0.8)).r;
	float faden = smoothstep(0.42, 0.8, a * 0.65 + b * 0.5);
	float rand = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float krone = exp(-ort.z * 1.1);
	float schaum = clamp(faden * 0.7 + rand * 0.55 + krone * 0.8, 0.0, 1.0);
	vec3 nass = mix(tint * vec3(0.35, 0.86, 0.9), vec3(0.95, 1.0, 1.0), schaum);
	float ader = smoothstep(0.35, 0.65, texture(rausch, vec2(ort.x / TAU * 2.0 + ort.z * 0.05, ort.z * 0.06)).r);
	vec3 satt = mix(tint, vec3(1.0, 0.95, 0.85), ader * 0.7);
	satt = mix(satt, vec3(0.62, 0.27, 0.07), smoothstep(0.75, 0.55, ort.z + 0.9 * b - 0.35)); // Karamell läuft vom Rand
	ALBEDO = mix(nass, satt, fest);
	EMISSION = nass * (0.16 + 0.22 * glow) * (1.0 - fest) + satt * max(glow - 0.5, 0.0) * 0.4 * fest;
	ROUGHNESS = mix(0.06, 0.28, fest);
	SPECULAR = 0.6;
	CLEARCOAT = 0.6;
	CLEARCOAT_ROUGHNESS = 0.08;
#ifndef FEST
	ALPHA = mix(0.62, 0.98, schaum);
#endif
}
