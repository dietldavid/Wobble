shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;
// Das Meer, solange es fest ist: dicke, seidige Vanillehaut.
#include "meer.gdshaderinc"
#include "meer_pudding.gdshaderinc"
#include "meer_kippen.gdshaderinc"

void fragment() {
	vec2 p = at.xz;
	float gap = hole_gap(p);
	if (state(p) <= 0.5 || gap < 0.0 || is_dry(p)) { discard; }
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float far = length(VERTEX);
	vec3 crest = wave_crest(p, base_y);

	// Falten: an Wellen und vor Buckeln gestaucht, auf dem Buckel glatt gespannt
	float wrinkle = 1.0;
	float tight = 0.0;
	float shadow = 0.0;
	vec2 press = vec2(0.0);
	for (int i = 0; i < wave_count; i++) { // Stauchung läuft vor dem Kamm her
		vec2 d = p - wave_a[i].xy;
		float r = max(length(d), 0.01);
		float k = (r - wave_a[i].z) / wave_b[i].y;
		float v = exp(-pow(k - 1.3, 2.0) * 1.4) * min(wave_a[i].w, 1.5) * wave_reach(wave_b[i].x, base_y);
		wrinkle += v * 1.4;
		press += d / r * cos(r * 11.0 + texture(t_cream, p / 19.0).b * 14.0) * v * 0.16;
	}
	for (int i = 0; i < bump_count; i++) {
		vec2 d = (p - bump[i].xy) / max(bump[i].z, 0.1);
		float r = length(d);
		if (r > 1.6) { continue; }
		float hill = min(bump[i].w * 0.4, 1.0);
		float ahead = dot(d, bump_dir[i].xy) / max(r, 0.01) * min(bump_dir[i].z, 1.0);
		tight = max(tight, smoothstep(1.0, 0.45, r) * hill);
		float v = exp(-pow((r - 1.02) * 5.0, 2.0)) * smoothstep(-0.1, 0.8, ahead) * hill;
		wrinkle += v * 1.6;
		press += d / max(r, 0.01) * cos(r * bump[i].z * 7.0 + texture(t_cream, p / 19.0).b * 9.0) * v * 0.3;
		vec2 b = vec2(dot(d, bump_dir[i].xy), dot(d, vec2(-bump_dir[i].y, bump_dir[i].x))); // Schatten des Wals
		float body = length(vec2(b.x * 1.15, b.y * (2.1 + max(-b.x, 0.0) * 2.0)));
		float tail = length(vec2((b.x + 0.86) * 5.0, abs(b.y) * 2.6 - 0.35));
		shadow = max(shadow, max(smoothstep(0.85, 0.35, body), smoothstep(0.8, 0.3, tail) * 0.8) * hill * step(0.5, dot(bump_dir[i].xy, bump_dir[i].xy))); // ohne Richtung kein Schatten, sonst wird die ganze Scheibe dunkel
	}
	wrinkle *= 1.0 - tight * 0.85;

	// Kippen: hinter der Grenze erst glatter Karamellspiegel, dann schießen Falten heraus
	float s = behind(p);
	float fresh = front.w > 0.5 ? exp(-max(s, 0.0) / 42.0) * step(front.z, 3000.0) : 0.0;
	wrinkle = mix(wrinkle, 0.05, smoothstep(0.55, 0.95, fresh)) + 2.2 * smoothstep(0.75, 0.45, fresh) * smoothstep(0.0, 0.3, fresh);
	Pudding pud = pudding(p, wrinkle, far);
	vec3 col = pud.col;
	col = mix(col, vec3(0.72, 0.24, 0.02), smoothstep(0.1, 0.85, fresh) * 0.9);
	col = mix(col, vec3(1.0, 0.95, 0.8), pud.bubble * fresh * 0.8);
	col = mix(col, fold * vec3(0.5, 0.42, 0.6), shadow * 0.62);
	col = mix(col, skin, tight * 0.25);
	vec2 slope = pud.slope + press * smoothstep(60.0, 15.0, far);
	float gloss = clamp(pud.gloss + fresh * 0.6 + tight * 0.35, 0.0, 1.0);
	vec3 glow = vec3(0.0);

	// Delle unter Klecks
	vec2 foot = p - klecks_ort.xz;
	float stand = smoothstep(1.3, 0.75, abs(klecks_ort.y - at.y)) ;
	float fr = length(foot);
	slope += foot / max(fr, 0.05) * (exp(-pow((fr - 0.42) * 5.5, 2.0)) * 0.4 - exp(-pow((fr - 0.8) * 5.0, 2.0)) * 0.2) * stand;
	col *= 1.0 - 0.28 * exp(-fr * fr * 4.0) * stand;

	// Wellenkämme: eigene rosa, fremde violett
	vec2 near = p - wave_hot.xy;
	float hot = wave_hot.z * exp(-dot(near, near) * 0.09);
	col = mix(col, vec3(1.0, 0.16, 0.36), crest.x * 0.82);
	col = mix(col, vec3(0.34, 0.08, 0.95), crest.y * 0.8);
	vec2 z = fract(p * 1.6) - 0.5;
	col = mix(col, mix(vec3(1.0, 0.02, 0.05), vec3(1.0, 0.85, 0.85), step(abs(z.x) + abs(z.y), 0.32)), crest.z);
	glow += vec3(1.0, 0.25, 0.4) * crest.x * (0.12 + hot * 1.5) + vec3(0.4, 0.1, 1.0) * crest.y * 0.12;

	// Dünne Haut: Eis mit Türkis darunter
	float glass = 0.0;
	for (int i = 0; i < thin_count; i++) {
		if (distance(p, thin[i].xy) > thin[i].z * 1.4) { continue; }
		float wob = (texture(t_cream, p / 11.0).b - 0.5) * 0.7;
		float r = distance(p, thin[i].xy) / max(thin[i].z, 0.1) + wob;
		float g = smoothstep(1.0, 0.93, r);
		vec2 c = crack_star(p, thin[i]);
		vec2 below = p + wv.xz / max(wv.y, 0.25) * -0.7; // Tiefe vortäuschen
		float veins = texture(t_water, below / 5.0 + wave_time * 0.01).a;
		float dots = texture(t_skin, below / 2.6 + vec2(0.0, wave_time * 0.03)).a;
		vec3 ice = mix(deep, tone, 0.45 + 0.55 * smoothstep(0.9, 0.0, r)) + vec3(0.7, 1.0, 0.9) * (veins * 0.1 + dots * 0.35);
		col = mix(col, ice * 0.6, g);
		float rim = smoothstep(0.5, 0.92, r + (texture(t_water, p / 4.0).b - 0.3) * 0.35) * g; // Reif wächst vom Rand herein
		col = mix(col, vec3(0.92, 1.0, 0.98), rim * 0.7);
		glow += ice * g * (1.0 - rim) * 0.34 * (0.8 + 0.2 * sin(wave_time * 2.0)) + vec3(1.0, 0.96, 0.75) * c.x * g * 2.4;
		slope = mix(slope, slope * 0.25, g);
		glass = max(glass, g);
	}
	gloss = max(gloss, glass);

	// Zielen: Risse und Gold im Umkreis. Schmelzen: Risse eilen der Grenze voraus.
	float zone = aim_zone(p);
	float crackle = cracks(p, zone * 0.8);
	if (front.w < 0.5) { crackle = max(crackle, cracks(p, smoothstep(-26.0, -2.0, s) * 1.1) * step(front.z, 3000.0)); }
	float bands = smoothstep(0.1, 0.0, abs(fract(lift * 1.25 + 0.5) - 0.5)) * smoothstep(0.25, 0.7, abs(lift)) * aim;
	glow += vec3(1.0, 0.62, 0.12) * crackle * 1.7 + vec3(0.35, 1.0, 0.95) * (aim_ring(p) * 1.2 + bands);
	glow += vec3(1.0, 0.68, 0.24) * seam_glow(p) * 2.2;

	// Lochrand: dick, hell, wie gebrochener Pudding
	col = mix(col, milk, smoothstep(0.32, 0.06, gap));
	col *= 1.0 - 0.35 * smoothstep(0.06, 0.0, gap);

	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	n = normalize(n - vec3(slope.x, 0.0, slope.y));
	float up = clamp(lift * 0.45, 0.0, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(FRONT_FACING ? n : -n, 0.0)).xyz);
	p_thin = clamp(0.22 + up * 0.8 + tight * 0.4 - pud.pool * 0.1, 0.0, 1.0);
	p_warm = mix(vec3(1.0, 0.5, 0.1), vec3(1.0, 0.75, 0.3), up) * (1.0 - glass);
	p_gloss = gloss;
	ALBEDO = col * (1.0 + clamp(lift, -0.6, 2.0) * 0.06);
	EMISSION = glow + vec3(1.0, 0.95, 0.85) * sugar(at, wv, far) * 0.55 * (1.0 - pud.pool) * (1.0 - glass);
	if (!FRONT_FACING) { EMISSION += skin * 0.4 + milk * pud.bubble * 0.25; } // von unten leuchtet der Pudding warm
	ROUGHNESS = mix(0.5, 0.1, gloss) + smoothstep(20.0, 200.0, far) * 0.25;
	SPECULAR = mix(0.28, 0.5, gloss) * mix(1.0, 0.35, smoothstep(30.0, 260.0, far));
}
