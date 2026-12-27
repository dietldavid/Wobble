shader_type spatial;
render_mode world_vertex_coords, depth_draw_never, shadows_disabled;
// Teilchen aus Kit.particles und Kit.burst: in der Luft Tropfen (blasse, kühle Farben sind klares Wasser, alles
// andere glänzende Sahne), unter Wasser Seifenblasen. Das Netz ist nur eine grobe Hülle, die runde Form wird je
// Bildpunkt gerechnet und bleibt darum auch dicht vor der Kamera glatt.
#include "becken/wasser.gdshaderinc"
instance uniform float blase = 0.0; // 1 = immer Blase (Kit.burst unter Wasser)

varying flat vec3 mitte;
varying flat vec3 achse; // Flugrichtung
varying flat vec2 maass; // Halbmesser, Streckung
varying flat vec4 ton; // Farbe, a = Klarheit
varying flat vec2 art; // Blase, Schiller
varying vec3 welt;

void vertex() {
	mitte = MODEL_MATRIX[3].xyz;
	achse = normalize(MODEL_MATRIX[1].xyz + vec3(0.0, 1e-6, 0.0));
	vec3 weg = VERTEX - mitte; // die Hülle ist eine Kugel um den Ursprung
	ton = vec4(pow(COLOR.rgb, vec3(2.2)), smoothstep(0.03, 0.12, COLOR.b - COLOR.r) * smoothstep(0.55, 0.7, COLOR.g));
	float pudding = smoothstep(0.88, 0.95, COLOR.r) * smoothstep(0.8, 0.85, COLOR.g) * smoothstep(0.38, 0.44, COLOR.b) * smoothstep(0.86, 0.8, COLOR.b);
	ton = mix(ton * vec4(1.0, mix(0.92, 1.0, ton.a), mix(0.88, 1.0, ton.a), 1.0), vec4(0.6, 1.0, 1.0, 1.0), pudding * wasser_klar); // im Flüssigen spritzt Limonade statt Pudding
	art = vec2(max(blase, smoothstep(0.0, 0.25, wasser_hoehe - mitte.y) * wasser_klar), dot(achse, vec3(0.9, 0.4, 0.7)));
	maass = vec2(length(weg), 1.0 + 0.45 * (1.0 - art.x) * smoothstep(0.7, 0.0, INSTANCE_CUSTOM.y));
	welt = mitte + weg * 1.2 * maass.y;
	VERTEX = welt;
}

void fragment() {
	// Schnitt des Blicks mit einem Ellipsoid entlang der Flugrichtung
	vec3 quer = abs(achse.y) < 0.95 ? normalize(cross(achse, vec3(0.0, 1.0, 0.0))) : normalize(cross(achse, vec3(1.0, 0.0, 0.0)));
	mat3 lage = mat3(quer, achse, cross(quer, achse));
	vec3 halb = max(maass.x, 1e-4) * vec3(1.0 / sqrt(maass.y), maass.y, 1.0 / sqrt(maass.y));
	vec3 o = (CAMERA_POSITION_WORLD - mitte) * lage / halb;
	vec3 d = (welt - CAMERA_POSITION_WORLD) * lage / halb;
	float dd = dot(d, d);
	float t = -dot(o, d) / dd;
	float h = length(o + d * t); // Abstand des Blicks von der Mitte, 1 = Umriss
	float rund = clamp((1.0 - h) / max(fwidth(h), 1e-4), 0.0, 1.0);
	if (rund <= 0.0) { discard; }
	vec3 p = o + d * (t - sqrt(max(1.0 - h * h, 0.0) / dd));
	vec3 nv = (VIEW_MATRIX * vec4(normalize(lage * (p / halb)), 0.0)).xyz;
	float rand = pow(h, 5.0);
	float fenster = smoothstep(0.24, 0.13, length((nv.xy - vec2(-0.34, 0.46)) * vec2(1.0, 1.25)));
	float sichel = smoothstep(0.5, 0.86, h) * smoothstep(0.98, 0.86, h) * smoothstep(0.2, 0.9, dot(normalize(nv.xy + 1e-4), vec2(0.6, -0.8)));

	// Sahne: satt und glänzend. Wasser: durchsichtig, am Rand dichter, gegenüber dem Licht hell.
	vec3 col = ton.rgb * mix(0.8, 0.65, rand);
	vec3 leucht = ton.rgb * (0.1 + 0.3 * sichel) + ton.rgb * sqrt(ton.rgb) * abglanz.rgb * 2.0 + 0.4 * fenster; // im Puddingbecken scheint der helle Pudding hindurch
	col = mix(col, ton.rgb * 0.75, ton.a);
	leucht = mix(leucht, ton.rgb * (0.1 + 0.75 * sichel) + vec3(0.9) * fenster, ton.a);
	float deck = mix(1.0, clamp(0.4 + 0.6 * rand + 0.5 * sichel + fenster, 0.0, 1.0), ton.a);

	// Seifenblase: dünner schillernder Rand, zwei Spiegelungen, innen fast leer
	vec3 schiller = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + h * 7.0 + nv.y * 2.5 + art.y * 6.0);
	vec3 haut = mix(vec3(0.82, 1.0, 1.0), schiller, 0.4) * mix(vec3(1.0), ton.rgb, 0.25);
	float ring = smoothstep(0.55, 0.97, h);
	leucht = mix(leucht, haut * (ring * 0.65 + sichel * 0.45) + vec3(1.0) * fenster, art.x);
	deck = mix(deck, clamp(0.07 + ring * 0.62 + sichel * 0.35 + fenster * 0.95, 0.0, 1.0), art.x);
	col *= 1.0 - art.x * 0.9;

	NORMAL = nv;
	ALBEDO = col;
	EMISSION = leucht;
	ROUGHNESS = 0.14;
	SPECULAR = 0.6;
	ALPHA = deck * rund;
}
