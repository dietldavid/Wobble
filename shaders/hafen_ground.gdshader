shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Boden der Puddingschüssel: Meeresgrund, Zuckerstrand, Wiese und ein Keksweg rund um die Bucht.
#include "surface.gdshaderinc"
#include "sugar.gdshaderinc"

uniform float shore = 24.0; // Höhe des Meeresspiegels
uniform float path_at = 51.0; // Radius des Wegs um die Mitte
uniform float dusk = 0.0;

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sugar_hash(vec3(i, 2.0)), sugar_hash(vec3(i + vec2(1.0, 0.0), 2.0)), f.x), mix(sugar_hash(vec3(i + vec2(0.0, 1.0), 2.0)), sugar_hash(vec3(i + vec2(1.0, 1.0), 2.0)), f.x), f.y);
}

void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float dist = length(VERTEX);
	float y = wpos.y - lift - shore;
	float n = soft(wpos.xz * 0.35) * 0.6 + soft(wpos.xz * 1.1) * 0.4;
	// Grund: tief blauviolett, oben türkis, mit tanzenden Lichtlinien
	vec3 bed = mix(vec3(0.05, 0.06, 0.3), vec3(0.2, 0.55, 0.62), smoothstep(-12.0, -2.0, y + n * 2.0));
	vec2 q = wpos.xz * 0.45;
	float net = abs(sin(q.x + sin(q.y * 1.3 + wave_time * 0.9)) * sin(q.y * 1.1 + sin(q.x * 0.9 - wave_time * 0.7)));
	float light = smoothstep(0.16, 0.0, net) * smoothstep(-0.2, -1.5, y) * smoothstep(-15.0, -3.0, y);
	vec3 sand = mix(vec3(1.0, 0.76, 0.46), vec3(1.0, 0.88, 0.66), n);
	sand *= 1.0 - 0.28 * smoothstep(0.45, 0.0, y); // nasser Saum
	vec3 meadow = mix(vec3(0.3, 0.68, 0.36), vec3(0.62, 0.86, 0.42), n);
	vec3 col = mix(bed, sand, smoothstep(-2.6, -0.5, y + n * 0.8));
	col = mix(col, meadow, smoothstep(0.95, 1.25, y + (n - 0.5) * 0.9));
	// Keksweg: runde Trittkekse im Zuckerguss
	float r = length(wpos.xz);
	float along = atan(wpos.x, wpos.z) * path_at;
	float way = smoothstep(2.1, 1.7, abs(r - path_at + sin(along * 0.12) * 0.7) + (n - 0.5) * 0.5) * smoothstep(0.4, 0.8, y);
	vec2 tile = vec2(along * 0.62, (r - path_at) * 0.62);
	tile.x += 0.5 * mod(floor(tile.y), 2.0);
	float biscuit = smoothstep(0.47, 0.41, length(fract(tile) - 0.5));
	col = mix(col, mix(vec3(1.0, 0.9, 0.82), vec3(0.72, 0.4, 0.17) * (0.85 + 0.3 * sugar_hash(vec3(floor(tile), 4.0))), biscuit), way);
	col = pow(col, vec3(2.0)); // Farben oben sind wie im Bildschirm gemeint
	vec3 glow = apply_crest(col, wn.y);
	ALBEDO = col;
	ROUGHNESS = mix(0.8, 0.35, smoothstep(0.5, 0.0, y));
	SPECULAR = 0.35;
	BACKLIGHT = col * 0.2;
	EMISSION = vec3(0.5, 1.0, 0.95) * light * 0.35 * (1.0 - dusk * 0.6) + vec3(1.0, 0.96, 0.9) * sugar(wpos, wv, dist) * 0.5 + glow;
}
