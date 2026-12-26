// Stoff der Puddinghaut: Farbe, Relief und Glanz an einer Stelle (Meter). Benutzt vom Meer, der Bahn und den Zimmerwänden.
uniform sampler2D t_cream : filter_linear_mipmap_anisotropic, repeat_enable; // Schlieren, Spiegel, Lage, Fäden
uniform sampler2D t_skin : filter_linear_mipmap_anisotropic, repeat_enable; // Steigung der Falten, Höhe, Bläschen
uniform vec3 skin : source_color = vec3(1.0, 0.72, 0.22);
uniform vec3 fold : source_color = vec3(0.96, 0.47, 0.08);
uniform vec3 milk : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 caramel : source_color = vec3(0.62, 0.2, 0.02);
uniform vec3 berry : source_color = vec3(0.78, 0.03, 0.16);

varying float p_thin; // wie stark Licht durchscheint
varying float p_gloss; // 0 matt … 1 Spiegel
varying vec3 p_warm;

struct Pudding { vec3 col; vec2 slope; float gloss; float bubble; float pool; };

const mat2 TURN_A = mat2(vec2(0.819, 0.574), vec2(-0.574, 0.819));
const mat2 TURN_B = mat2(vec2(0.342, -0.94), vec2(0.94, 0.342));

// wrinkle = Stärke der Falten (1 normal), far = Abstand zur Kamera
Pudding pudding(vec2 p, float wrinkle, float far) {
	Pudding o;
	vec4 big = texture(t_cream, TURN_A * p / 407.0);
	vec4 mid = texture(t_cream, TURN_B * p / 113.0 + big.b * 0.2);
	vec4 near = texture(t_cream, p / 37.0 + 0.37);
	vec4 s = texture(t_skin, p / 9.5);
	vec4 s2 = texture(t_skin, TURN_A * p / 31.0);
	// Schlieren in drei Größen; Ruhezonen dazwischen, damit nichts gleichmäßig wirkt
	float calm = smoothstep(0.42, 0.62, mid.b);
	float cream = smoothstep(0.3, 0.62, big.r) * 0.9;
	cream = max(cream, smoothstep(0.26, 0.5, mid.r));
	cream = max(cream, smoothstep(0.3, 0.55, near.r) * calm);
	cream = max(cream, near.a * calm * 0.32 + mid.a * 0.4 * (1.0 - calm));
	o.pool = smoothstep(0.80, 0.812, mid.g + (near.b - 0.5) * 0.05);
	float shore = smoothstep(0.785, 0.80, mid.g + (near.b - 0.5) * 0.05) - o.pool;
	float deep_pool = smoothstep(0.81, 0.9, mid.g);
	cream *= 1.0 - o.pool;
	o.col = mix(skin, fold, clamp((0.55 - s.b) * 0.5 * wrinkle + (0.5 - big.b) * 0.7 + (0.5 - near.b) * 0.35, 0.0, 0.55));
	o.col = mix(o.col, milk, cream * 0.92);
	vec3 syrup = big.b > 0.53 ? berry : caramel;
	o.col = mix(o.col, mix(syrup * 1.7 + 0.03, syrup, deep_pool), o.pool);
	o.col *= 1.0 - shore * 0.2;
	float fade = smoothstep(70.0, 12.0, far);
	o.slope = ((s.rg - 0.5) * 0.22 * fade * (0.35 + 0.65 * calm) + (s2.rg - 0.5) * 0.17 * smoothstep(220.0, 30.0, far)) * wrinkle * (1.0 - o.pool * 0.95) * (1.0 - cream * 0.45);
	o.bubble = s.a * fade;
	o.gloss = clamp(0.5 + 0.2 * calm - cream * 0.25 + o.pool, 0.0, 1.0);
	return o;
}

// Licht: weiches Streuen unter der Haut, warmes Durchscheinen gegen die Sonne, Glasurglanz ohne Ausbrennen.
void light() {
	float nl = dot(NORMAL, LIGHT);
	float wrap = clamp((nl + 0.35) / 1.35, 0.0, 1.0);
	vec3 bleed = pow(vec3(wrap), vec3(0.75, 1.0, 1.35));
	vec3 shade = pow(vec3(clamp(ATTENUATION, 0.0, 1.0)), vec3(0.62, 0.9, 1.15));
	DIFFUSE_LIGHT += LIGHT_COLOR * bleed * shade / PI;
	float through = pow(clamp(dot(VIEW, -normalize(LIGHT + NORMAL * 0.45)), 0.0, 1.0), 2.5);
	DIFFUSE_LIGHT += LIGHT_COLOR * p_warm * shade * (through * 1.6 + 0.25 * p_thin) * p_thin / PI;
	vec3 half_way = normalize(LIGHT + VIEW);
	float nh = max(dot(NORMAL, half_way), 0.0);
	float tight = pow(nh, mix(160.0, 900.0, p_gloss)) * mix(0.5, 1.5, p_gloss);
	float broad = pow(nh, 26.0) * 0.13;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * (tight + broad) * smoothstep(-0.05, 0.15, nl);
}
