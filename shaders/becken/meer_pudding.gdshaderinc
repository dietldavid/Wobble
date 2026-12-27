// Stoff der Puddinghaut: Farbe, Relief und Glanz an einer Stelle (Meter). Benutzt vom Meer, der Bahn und den Zimmerwänden.
uniform sampler2D t_cream : filter_linear_mipmap_anisotropic, repeat_enable; // Schlieren, Spiegel, Lage, Fäden
uniform sampler2D t_skin : filter_linear_mipmap_anisotropic, repeat_enable; // Steigung der Falten, Höhe, Bläschen
uniform vec3 skin : source_color = vec3(1.0, 0.75, 0.3);
uniform vec3 fold : source_color = vec3(0.95, 0.5, 0.12);
uniform vec3 milk : source_color = vec3(1.0, 0.92, 0.77);
uniform vec3 caramel : source_color = vec3(0.62, 0.2, 0.02);
uniform vec3 berry : source_color = vec3(0.8, 0.02, 0.13);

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
	vec2 warp = 0.06 * vec2(sin(p.y / 53.0 + sin(p.x / 91.0)), sin(p.x / 47.0 + 1.3)); // gerechnet, nicht aus der Textur: deren 256 Stufen machen Zacken
	vec4 mid = texture(t_cream, TURN_B * p / 113.0 + warp);
	vec4 near = texture(t_cream, p / 37.0 + 0.37);
	vec4 s = texture(t_skin, p / 9.5);
	vec4 s2 = texture(t_skin, TURN_A * p / 31.0);
	// Schlieren in drei Größen; Ruhezonen dazwischen, damit nichts gleichmäßig wirkt
	float calm = smoothstep(0.42, 0.62, mid.b);
	float cream = smoothstep(0.3, 0.62, big.r) * 0.9 * smoothstep(35.0, 130.0, far); // nah zu grob aufgelöst
	cream = max(cream, smoothstep(0.26, 0.5, mid.r));
	cream = max(cream, smoothstep(0.3, 0.55, near.r) * calm);
	cream = max(cream, near.a * calm * 0.32 + mid.a * 0.4 * (1.0 - calm));
	float lake = mid.g + (near.b - 0.5) * 0.05;
	if (far < 60.0 && lake > 0.74 && lake < 0.86) { // aus der Nähe weichgezeichnet: 256 Stufen allein machen Treppen am Ufer
		vec2 ufer = TURN_B * p / 113.0 + warp;
		const float w = 0.0034;
		float soft = texture(t_cream, ufer + vec2(w, w * 0.4)).g + texture(t_cream, ufer + vec2(-w * 0.4, w)).g + texture(t_cream, ufer - vec2(w, w * 0.4)).g + texture(t_cream, ufer + vec2(w * 0.4, -w)).g;
		lake = mix((mid.g + soft) * 0.2 + 0.006 * sin(p.x * 1.7 + sin(p.y * 1.3) * 2.0) + 0.005 * sin(p.y * 2.3 + p.x * 0.6), lake, smoothstep(40.0, 60.0, far));
	}
	o.pool = smoothstep(0.80, 0.812, lake);
	float shore = smoothstep(0.785, 0.80, lake) - o.pool;
	float deep_pool = smoothstep(0.81, 0.9, mid.g);
	cream *= 1.0 - o.pool;
	o.col = mix(skin, fold, clamp((0.55 - s.b) * 0.5 * wrinkle + (0.5 - big.b) * 0.7 + (0.5 - near.b) * 0.35, 0.0, 0.55));
	o.col = mix(o.col, milk, cream * 0.84);
	vec3 syrup = big.b > 0.53 ? berry : caramel;
	o.col = mix(o.col, mix(syrup * 1.35, syrup, deep_pool), o.pool);
	// Im Sirup ziehen helle Schlieren, am Ufer schimmert er durch, nah sieht man Kernchen
	float streak = smoothstep(0.34, 0.62, near.r * 0.55 + near.a * 0.45 + (s2.b - 0.5) * 0.25) * o.pool;
	o.col = mix(o.col, syrup * 1.5 + vec3(0.14, 0.05, 0.05), streak * 0.55);
	o.col += syrup * o.pool * (1.0 - smoothstep(0.812, 0.85, lake)) * 0.5;
	o.col = mix(o.col, vec3(1.0, 0.78, 0.4), smoothstep(0.62, 0.8, s.a) * o.pool * smoothstep(38.0, 10.0, far) * 0.7);
	o.col *= 1.0 - shore * 0.2;
	float fade = smoothstep(70.0, 12.0, far);
	vec2 thick = vec2(0.0); // Sahne liegt dick auf
	if (far < 45.0) {
		float e = 0.22;
		vec2 g = vec2(textureLod(t_cream, TURN_B * (p + vec2(e, 0.0)) / 113.0 + warp, 1.0).r - textureLod(t_cream, TURN_B * (p - vec2(e, 0.0)) / 113.0 + warp, 1.0).r,
			textureLod(t_cream, TURN_B * (p + vec2(0.0, e)) / 113.0 + warp, 1.0).r - textureLod(t_cream, TURN_B * (p - vec2(0.0, e)) / 113.0 + warp, 1.0).r);
		thick = clamp(g * 0.55, vec2(-0.3), vec2(0.3)) * smoothstep(45.0, 15.0, far) * (1.0 - o.pool);
	}
	o.slope = ((s.rg - 0.5) * 0.34 * fade * (0.35 + 0.65 * calm) + (s2.rg - 0.5) * 0.17 * smoothstep(220.0, 30.0, far)) * wrinkle * (1.0 - o.pool * 0.95) * (1.0 - cream * 0.4) + thick;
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
	float tight = pow(nh, mix(240.0, 1500.0, p_gloss)) * mix(0.15, 0.85, p_gloss);
	float broad = pow(nh, 26.0) * 0.06;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * (tight + broad) * smoothstep(-0.05, 0.15, nl);
}
