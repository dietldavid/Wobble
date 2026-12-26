shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, skip_vertex_transform;
// Wolkenmeer aus Zuckerwatte unter der Etagere, y etwa -45 bis 0.
#include "himmel.gdshaderinc"
uniform sampler2D t_puff : filter_linear_mipmap, repeat_enable; // R Ballen, G Fasern
uniform float h_energy = 1.5;
varying vec3 at;

float puff(vec2 p, float lod) {
	float a = textureLod(t_puff, p / 1150.0, lod).r;
	float b = textureLod(t_puff, vec2(p.y, -p.x) / 410.0 + 0.3, lod).r;
	return a * 0.68 + b * 0.32;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at.y = -46.0 + 62.0 * puff(at.xz, 2.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

void fragment() {
	vec3 d = at - CAMERA_POSITION_WORLD;
	float far = length(d);
	d /= far;
	float e = 5.0 + far * 0.006;
	float lod = clamp(log2(e / 1.6), 0.0, 6.0);
	float h = puff(at.xz, lod);
	vec2 g = vec2(puff(at.xz + vec2(e, 0.0), lod) - h, puff(at.xz + vec2(0.0, e), lod) - h) / e * 74.0;
	float fluff = textureLod(t_puff, at.xz / 97.0, max(lod - 1.0, 0.0)).g;
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	float nl = clamp((dot(n, h_dir) + 0.45) / 1.45, 0.0, 1.0);
	float open = smoothstep(0.3, 0.75, h); // Täler dunkler
	vec3 candy = mix(vec3(1.0, 0.76, 0.88), vec3(0.96, 0.97, 1.0), smoothstep(0.35, 0.7, h + (fluff - 0.5) * 0.3));
	vec3 col = candy * (h_shade * mix(0.42, 0.82, open) + h_sun * nl * nl * h_energy * 0.62 * mix(0.6, 1.0, open));
	col += h_sun * pow(max(dot(d, h_dir), 0.0), 4.0) * h_glow * open * 0.35 + (fluff - 0.5) * 0.05;
	vec3 flat_d = normalize(vec3(d.x, 0.0, d.z));
	ALBEDO = mix(col, himmel_grund(flat_d), smoothstep(250.0, 3400.0, far));
}
