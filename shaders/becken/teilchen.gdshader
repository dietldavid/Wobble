shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;
// Schwebeteilchen: Zuckerstaub und Bläschen in einem Würfel, der mit der Kamera wandert.
uniform vec3 tone : source_color;
uniform float light = 1.0;
uniform float wave_time = 0.0;
uniform float level = 0.0;
const float BOX = 18.0;
varying float glow;
varying float bubble;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	bubble = step(0.8, r.x);
	vec3 drift = vec3(sin(wave_time * 0.23 + r.y * TAU) * 0.8, 0.0, cos(wave_time * 0.19 + r.z * TAU) * 0.8);
	drift.y = bubble * wave_time * (0.5 + r.w * 0.9) + (1.0 - bubble) * sin(wave_time * 0.3 + r.w * TAU) * 0.5;
	vec3 p = MODEL_MATRIX[3].xyz * BOX + drift;
	p = CAMERA_POSITION_WORLD + mod(p - CAMERA_POSITION_WORLD, BOX) - BOX * 0.5;
	float d = distance(p, CAMERA_POSITION_WORLD);
	glow = smoothstep(0.7, 2.2, d) * smoothstep(BOX * 0.5, BOX * 0.3, d) * step(p.y, level - 0.05);
	float size = mix(0.02 + 0.035 * r.y * r.y, 0.03 + 0.05 * r.z, bubble);
	glow *= 0.45 + 0.55 * sin(wave_time * (0.8 + r.z) + r.w * 40.0) * (1.0 - bubble) + bubble * 0.4;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz + vec3(VERTEX.xy * size * 2.0, 0.0);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float mote = smoothstep(1.0, 0.0, r);
	float ring = smoothstep(1.0, 0.86, r) * smoothstep(0.5, 0.9, r) + smoothstep(0.3, 0.05, length(UV - vec2(0.36, 0.34))) * 0.9;
	ALBEDO = mix(vec3(1.0, 0.94, 0.72) * mote * mote, (tone + 0.5) * ring * 0.55, bubble) * max(glow, 0.0) * light;
}
