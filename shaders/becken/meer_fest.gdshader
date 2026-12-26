shader_type spatial;
render_mode cull_disabled, skip_vertex_transform, diffuse_burley, specular_schlick_ggx;
// Das Meer, solange es fest ist: Puddinghaut mit weichen Runzeln.
#include "meer.gdshaderinc"

void fragment() {
	if (state(at.xz) <= 0.5 || hole_gap(at.xz) < 0.0 || is_dry(at.xz)) { discard; }
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float far = length(VERTEX);
	float edge = abs(distance(at.xz, front.xy) - front.z);
	float line = smoothstep(1.6, 0.0, edge) * step(front.z, 200.0);

	float f = folds(at.xz);
	vec3 crest = wave_crest(at.xz, base_y);
	vec3 dry = mix(skin, fold, clamp(smoothstep(0.55, 0.05, f) * 0.22 - lift * 0.05, 0.0, 0.5));
	dry *= 0.94 + 0.06 * soft_noise(at.xz * 0.12) + clamp(lift, -1.0, 3.0) * 0.03;
	float swirl = smoothstep(0.2, 0.04, cream_net(at.xz + (soft_noise(at.xz * 0.6) - 0.5) * 0.8, 0.0));
	dry = mix(dry, vec3(1.0, 0.95, 0.84), swirl * 0.7);
	vec2 near = at.xz - wave_hot.xy;
	float hot = wave_hot.z * exp(-dot(near, near) * 0.09);
	dry = mix(dry, vec3(1.0, 0.35, 0.45), crest.x * 0.75);
	dry = mix(dry, vec3(0.45, 0.15, 1.0), crest.y * 0.7);
	vec3 dry_e = vec3(1.0, 0.35, 0.45) * crest.x * (0.1 + hot * 1.4);
	for (int i = 0; i < thin_count; i++) {
		vec2 c = crack_star(at.xz, thin[i]);
		dry = mix(dry, tone, c.y * 0.8);
		dry_e += tone * c.y * 0.35 + vec3(1.0, 0.98, 0.8) * c.x * 1.6;
	}
	float gap = hole_gap(at.xz);
	dry = mix(dry, vec3(1.0, 0.96, 0.86), smoothstep(0.25, 0.0, gap));
	NORMAL = normalize(NORMAL - vec3(dFdx(f), dFdy(f), 0.0) * 9.0 * smoothstep(40.0, 8.0, far));

	float bands = smoothstep(0.1, 0.0, abs(fract(lift * 1.25 + 0.5) - 0.5)) * smoothstep(0.25, 0.7, abs(lift));
	ALBEDO = dry;
	EMISSION = dry_e + dry * 0.06 + vec3(0.4, 1.0, 1.0) * bands * aim * 1.2 + vec3(1.0, 0.95, 0.8) * line * 1.8 + vec3(1.0, 0.96, 0.9) * sugar(at, wv, far) * 0.5;
	ROUGHNESS = 0.24;
	SPECULAR = 0.45;
	CLEARCOAT = 0.6;
	CLEARCOAT_ROUGHNESS = 0.2;
	BACKLIGHT = dry * 0.25;
}
