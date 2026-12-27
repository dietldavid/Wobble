// Stoff der Limonade: Brechung, Tiefenfarbe, Himmelsspiegel, Glitzer, Schaum; von unten das helle Fenster.
#include "himmel.gdshaderinc"
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float light = 1.0; // Tageshelligkeit im Wasser
uniform vec4 fog_deep = vec4(0.0, 0.1, 0.3, 0.0); // Nebelfarbe unter Wasser (linear)
uniform vec2 fog_range = vec2(10.0, 110.0);

vec2 ripple(vec2 p, float t, float far) { // Steigung kleiner Wellen
	vec2 a = texture(t_water, p / 17.0 + vec2(t * 0.021, t * 0.013)).rg - 0.5;
	vec2 b = texture(t_water, p.yx / 6.1 + vec2(-t * 0.043, t * 0.031)).gr - 0.5;
	vec2 c = texture(t_water, vec2(p.y * 0.8 + p.x * 0.6, p.x * 0.8 - p.y * 0.6) / 83.0 + t * 0.006).rg - 0.5;
	float close = smoothstep(150.0, 15.0, far); // fern nur noch lange Dünung, sonst flimmert es
	return (a * 0.42 + b * 0.24) * (0.06 + 0.94 * close) + c * 0.16;
}

vec3 bottle(vec3 bed, float thick, float far) { // Licht, das durch thick Meter Limonade kommt
	vec3 pass = exp(-thick * vec3(0.24, 0.035, 0.035));
	vec3 body = mix(mix(tone, vec3(0.75, 1.0, 0.55), 0.2 * exp(-thick * 0.35)), deep, mix(0.76, 0.25, smoothstep(80.0, 700.0, far)) * (1.0 - exp(-thick * 0.03))) * light;
	return bed * pass + body * (1.0 - exp(-thick * 0.16));
}

// n = Normale (Welt, nach oben), v = zur Kamera, z = Tiefe (VERTEX.z), foam 0..1
vec3 lemonade_top(vec3 n, vec3 v, vec3 vertex, vec2 uv, mat4 from_clip, mat4 to_view, float foam, float shore, vec2 p, float t) {
	float far = -vertex.z;
	vec4 q = from_clip * vec4(uv * 2.0 - 1.0, textureLod(depth_tex, uv, 0.0).r, 1.0);
	float thick = max(vertex.z - q.z / q.w, 0.0);
	vec2 bend = (to_view * vec4(n.x, 0.0, n.z, 0.0)).xy * min(thick, 3.0) * 0.32 / max(far, 1.0);
	vec4 q2 = from_clip * vec4((uv + bend) * 2.0 - 1.0, textureLod(depth_tex, uv + bend, 0.0).r, 1.0);
	float thick2 = vertex.z - q2.z / q2.w;
	if (thick2 < 0.05) { bend = vec2(0.0); } else { thick = thick2; }
	vec3 col = bottle(textureLod(screen_tex, uv + bend, 0.0).rgb, min(thick, 90.0) * length(vertex) / far, far);
	// Himmel im Spiegel, Glitzer aus vielen kleinen Flächen statt eines grellen Flecks
	float facing = clamp(dot(n, v), 0.0, 1.0);
	float fres = 0.02 + 0.98 * pow(1.0 - facing, 5.0);
	vec3 r = reflect(-v, n);
	r.y = abs(r.y) + 0.02;
	col = mix(col, himmel(normalize(r), 2.0), min(fres, mix(0.7, 0.26, smoothstep(40.0, 500.0, far))));
	vec2 fine = (texture(t_water, p / 2.3 + t * 0.05).rg + texture(t_water, p.yx / 3.7 - t * 0.04).gr - 1.0) * smoothstep(90.0, 10.0, far);
	vec3 spark_n = normalize(n + vec3(fine.x, 0.0, fine.y) * 0.8);
	float spark = pow(max(dot(reflect(-v, spark_n), h_dir), 0.0), 420.0);
	col += h_sun * min(spark * 3.0, 1.6) * light;
	// Schaum: Ufersaum und Kämme, aus einem Bläschennetz
	float lace = texture(t_water, p / 4.2 + vec2(t * 0.02, -t * 0.015)).b;
	float froth = shore * smoothstep(0.95, 0.0, thick + (lace - 0.4) * 0.35);
	froth = max(froth, foam);
	froth = smoothstep(0.35, 0.75, froth * (0.55 + lace * 0.8));
	return mix(col, vec3(1.0, 0.99, 0.94) * (0.45 + 0.6 * light), froth * 0.93);
}

vec2 im_bild(vec2 uv) { // gespiegelt statt geklemmt, sonst zieht der Bildrand Streifen
	return 1.0 - abs(1.0 - abs(uv));
}

vec3 water_far(vec3 d) { // Farbe des tiefen Wassers in eine Richtung
	return fog_deep.rgb + tone * light * pow(smoothstep(-0.55, 1.0, d.y), 1.7) * 0.55;
}

// Von unten: innerhalb von 48 Grad sieht man hinaus, ringsum spiegelt die Fläche.
vec3 lemonade_below(vec3 n, vec3 v, vec3 vertex, vec2 uv, mat4 from_clip, mat4 to_view, vec2 p, float t) {
	vec3 down = -n;
	vec3 out_dir = refract(-v, down, 1.333);
	float facing = clamp(dot(down, v), 0.0, 1.0);
	float open = smoothstep(0.655, 0.72, facing);
	vec3 r = reflect(-v, down);
	vec3 mirror = water_far(r) * 1.05;
	float net = texture(t_water, p / 15.0 + t * 0.012).a * texture(t_water, p.yx / 11.0 - t * 0.011).a;
	mirror += (tone * 0.5 + vec3(0.35, 0.4, 0.2)) * net * 0.95 * light;
	vec3 sky_col = vec3(0.0);
	if (open > 0.0) {
		sky_col = himmel(normalize(out_dir + vec3(0.0, 0.04, 0.0)), 1.0) * 1.05;
		sky_col += h_sun * light * (pow(max(dot(out_dir, h_dir), 0.0), 60.0) * 1.4 + net * 0.12);
		vec2 shift = im_bild(uv + (to_view * vec4(n.x, 0.0, n.z, 0.0)).xy * 0.12);
		float raw = textureLod(depth_tex, shift, 0.0).r;
		vec4 q = from_clip * vec4(shift * 2.0 - 1.0, raw, 1.0);
		float dist = length(q.xyz / q.w);
		float fog = pow(smoothstep(fog_range.x, fog_range.y, dist), 0.8);
		vec3 thing = (textureLod(screen_tex, shift, 0.0).rgb - fog_deep.rgb * fog) / max(1.0 - fog, 0.1); // Nebel herausrechnen
		float real = step(0.00001, raw) * smoothstep(0.8, 0.45, fog) * step(length(vertex), dist);
		sky_col = mix(sky_col, max(thing, vec3(0.0)), real);
	}
	vec3 col = mix(mirror, sky_col, open);
	float rim = smoothstep(0.62, 0.68, facing) * smoothstep(0.78, 0.7, facing); // heller Rand des Fensters
	return col + (tone + vec3(0.4)) * rim * 0.28 * light;
}
