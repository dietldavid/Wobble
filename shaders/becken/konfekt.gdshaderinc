// Ein Material für alle gebackenen Modelle. Der Stoff steckt im Punkt:
// COLOR = Farbe (sRGB), Alpha 0 = einfärbbar; CUSTOM0 = Stoffnummer, Verdeckung, Krümmung, Dicke.
// Reihenfolge der Stoffe wie in tools/baecker/kern/Look.cs.
#include "wasser.gdshaderinc"

uniform sampler2DArray struktur : repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform vec3 tint : source_color = vec3(1.0);
instance uniform float glow = 0.0;
instance uniform float flash = 0.0;

//                              rau   Glanz Lack  Lackrauheit
const vec4 OBERFLAECHE[16] = {
	vec4(0.30, 0.50, 0.70, 0.10), vec4(0.18, 0.50, 0.90, 0.06), vec4(0.55, 0.45, 0.00, 0.30), vec4(0.58, 0.32, 0.10, 0.38),
	vec4(0.90, 0.18, 0.00, 0.50), vec4(0.78, 0.28, 0.00, 0.50), vec4(0.62, 0.34, 0.10, 0.40), vec4(0.34, 0.50, 0.50, 0.17),
	vec4(0.09, 0.48, 0.80, 0.04), vec4(0.10, 0.60, 1.00, 0.04), vec4(0.24, 0.60, 0.30, 0.12), vec4(0.14, 0.50, 1.00, 0.05),
	vec4(0.88, 0.25, 0.00, 0.50), vec4(0.80, 0.25, 0.00, 0.50), vec4(0.30, 0.50, 0.70, 0.12), vec4(0.60, 0.30, 0.00, 0.50)};
//                              Kacheln/m Relief Farbe in Poren  helle Kanten
const vec4 RELIEF[16] = {
	vec4(0.60, 0.10, 0.05, 0.10), vec4(0.80, 0.12, 0.04, 0.08), vec4(0.85, 0.75, 0.30, 0.25), vec4(0.55, 0.20, 0.14, 0.10),
	vec4(0.70, 0.70, 0.62, 0.16), vec4(0.65, 0.65, 0.60, 0.28), vec4(0.60, 0.40, 0.45, 0.30), vec4(0.55, 0.12, 0.12, 0.30),
	vec4(0.50, 0.05, 0.00, 0.60), vec4(0.45, 0.14, 0.04, 0.25), vec4(0.70, 0.12, 0.15, 0.35), vec4(0.40, 0.04, 0.00, 0.12),
	vec4(0.21, 0.50, 0.22, 0.10), vec4(0.80, 0.42, 0.35, 0.22), vec4(0.70, 0.20, 0.15, 0.10), vec4(0.50, 0.05, 0.00, 0.00)};
//                              weicher Schatten, Durchleuchten, Glitzer, frei
const vec4 LICHT[16] = {
	vec4(0.30, 0.10, 0.0, 0.0), vec4(0.30, 1.00, 0.0, 0.0), vec4(0.35, 0.75, 1.0, 0.0), vec4(0.55, 0.28, 0.0, 0.0),
	vec4(0.30, 0.06, 0.0, 0.0), vec4(0.15, 0.00, 0.0, 0.0), vec4(0.15, 0.10, 0.0, 0.0), vec4(0.10, 0.00, 0.0, 0.0),
	vec4(0.25, 0.95, 0.8, 0.0), vec4(0.25, 0.95, 0.0, 0.0), vec4(0.00, 0.00, 0.0, 0.0), vec4(0.20, 0.06, 0.0, 0.0),
	vec4(0.25, 0.00, 0.7, 0.0), vec4(0.40, 0.20, 0.0, 0.0), vec4(0.35, 0.25, 0.0, 0.0), vec4(0.30, 0.00, 0.0, 0.0)};
// Farbfaktor in den Vertiefungen
const vec3 TIEF[16] = {
	vec3(0.92, 0.86, 0.88), vec3(0.85, 0.75, 0.75), vec3(0.80, 0.66, 0.70), vec3(0.96, 0.86, 0.76),
	vec3(0.70, 0.48, 0.28), vec3(0.52, 0.30, 0.15), vec3(0.62, 0.36, 0.16), vec3(0.75, 0.66, 0.60),
	vec3(0.85, 0.75, 0.75), vec3(0.80, 0.62, 0.50), vec3(0.55, 0.42, 0.28), vec3(0.90, 0.90, 0.95),
	vec3(0.76, 0.60, 0.42), vec3(0.86, 0.74, 0.68), vec3(0.72, 0.62, 0.66), vec3(1.0)};

#ifdef WAL // gebogene Körper: Achsen wechseln von Punkt zu Punkt
#define EBEN
#else
#define EBEN flat
#endif
varying flat int stoff;
varying EBEN vec3 achse_x;
varying EBEN vec3 achse_y;
varying EBEN vec3 achse_z;
varying vec3 farbe;
varying vec3 ort; // Ort im Modell, in echten Metern
varying vec3 quer; // Normale im Modell
varying vec3 welt;
varying vec3 form; // Verdeckung, Krümmung, Dicke
varying vec4 fuers_licht; // Lack, Lackrauheit, weicher Schatten, Durchleuchten
varying float funkel; // Glitzer, nur im direkten Licht
varying vec3 kern_farbe; // Farbe des durchscheinenden Lichts

#ifdef LEBENDIG
#include "../wave.gdshaderinc"
instance uniform float sway = 0.0; // so weit wiegt sich die Spitze (m)
instance uniform float wobble = 0.0; // Zittern, 0..1
instance uniform float tall = 2.0; // Höhe des Modells
instance uniform float on_wave = 0.0; // reitet auf der Puddinghaut
instance uniform float base_y = 0.0;
instance uniform float fade = 0.0; // unter diesem Abstand zur Kamera wird es löchrig

vec3 bewegen(vec3 p, vec3 fuss, vec3 hoch, float groesse) {
	float k = clamp(dot(p - fuss, hoch) / max(tall * groesse, 0.01), 0.0, 1.3);
	if (sway > 0.0) {
		float ph = fuss.x * 1.7 + fuss.z * 2.3;
		vec2 weg = vec2(sin(wave_time * 1.15 + ph + k * 1.6), cos(wave_time * 0.9 + ph * 1.3 + k * 1.3)) * sway;
		vec3 d = p - klecks_ort;
		float nah = length(d);
		weg += normalize(d.xz + 1e-4) * smoothstep(1.9, 0.4, nah) * min(sway * 4.0, 0.9);
		vec3 e = p - puls_ort.xyz;
		float welle = (length(e) - puls_ort.w) / max(puls_kraft.y, 0.1);
		weg += normalize(e.xz + 1e-4) * exp(-welle * welle) * puls_kraft.x * min(sway * 3.0, 0.8);
		p.xz += weg * k * k * groesse;
		p.y -= dot(weg, weg) * k * k * 0.25 * groesse;
	}
	if (wobble > 0.0) {
		float t = wave_time * 13.0;
		p.xz += vec2(sin(t), cos(t * 0.83)) * wobble * k * 0.16 * groesse;
		p = fuss + (p - fuss) * (vec3(1.0) + (hoch * 1.5 - 0.5) * sin(t * 1.21) * wobble * 0.13);
	}
	if (on_wave > 0.0) {
		float h = wave_lift(fuss.xz, base_y);
		vec2 hang = vec2(wave_lift(fuss.xz + vec2(0.3, 0.0), base_y), wave_lift(fuss.xz + vec2(0.0, 0.3), base_y)) - h;
		p.xz -= hang / 0.3 * (p.y - fuss.y) * 0.5 * on_wave;
		p.y += (h + wave_idle(fuss.xz)) * on_wave;
	}
	return p;
}
#endif

#ifdef WAL
// Kette von Wirbeln entlang Z, berechnet in scripts/becken/wal.gd
uniform vec4 wirbel_ort[15];
uniform vec4 wirbel_dreh[15]; // Quaternionen
uniform int wirbel_zahl = 0; // 0 = starres Teil
uniform float wirbel_start = -12.0;
uniform float wirbel_schritt = 2.0;
uniform float maul = 0.0; // Kiefer weiter öffnen als gebacken (rad), unter 0 schließen
uniform bool hat_maul = false;
uniform float starr_z = 99.0; // ab hier nach hinten erstarrt
uniform float teil_z = 0.0; // Lage eines Anbauteils am Körper
uniform vec3 starr_farbe : source_color = vec3(1.0, 0.8, 0.42);
varying float fest;
varying float naht;

vec3 drehen(vec4 q, vec3 v) {
	return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

float lippe(float z) {
	float t = max(-5.4 - z, 0.0);
	return exp(-t * 0.75) - 1.0 - 0.02 * t;
}

// 1 = gehört zum Unterkiefer; gleiche Rechnung wie _jaw() in wal.gd
float kiefer(vec3 q) {
	float z = q.z + 5.4;
	float y = q.y * 0.99027 - z * 0.13917; // Spalt halb geschlossen, dann liegt die Lippenlinie in der Mitte
	float e = mix(0.03, 1.3, smoothstep(-1.6, 0.4, z));
	return (1.0 - smoothstep(-e, e, y - lippe(q.y * 0.13917 + z * 0.99027 - 5.4))) * (1.0 - smoothstep(-0.3, 2.6, z));
}
#endif

void vertex() {
	stoff = int(CUSTOM0.r * 255.0 + 0.5);
	form = CUSTOM0.gba;
	form.y = form.y * 2.0 - 1.0;
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	vec3 ton = INSTANCE_CUSTOM.a > 0.0 ? INSTANCE_CUSTOM.rgb : tint; // MultiMesh bringt seine Farbe je Stück mit
	farbe = mix(ton * c, c, COLOR.a);
	vec3 m = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	achse_x = MODEL_MATRIX[0].xyz / m.x;
	achse_y = MODEL_MATRIX[1].xyz / m.y;
	achse_z = MODEL_MATRIX[2].xyz / m.z;
#ifdef WAL
	vec3 q = VERTEX;
	vec3 nq = NORMAL;
	vec4 dreh = vec4(0.0, 0.0, 0.0, 1.0);
	ort = q * pow(m.x * m.y * m.z, 1.0 / 3.0);
	quer = nq;
	fest = smoothstep(starr_z - 0.7, starr_z + 0.7, q.z + teil_z + sin(q.x * 2.1 + q.y * 1.7) * 0.35);
	naht = starr_z > 17.0 || starr_z < -14.0 ? 0.0 : exp(-pow((q.z + teil_z - starr_z) / 0.55, 2.0));
	if (hat_maul) {
		float w = -maul * kiefer(q) * 0.5;
		dreh = vec4(sin(w), 0.0, 0.0, cos(w));
		q = drehen(dreh, q - vec3(0.0, 0.0, -5.4)) + vec3(0.0, 0.0, -5.4);
		nq = drehen(dreh, nq);
	}
	if (wirbel_zahl > 0) {
		float u = clamp((VERTEX.z - wirbel_start) / wirbel_schritt, 0.0, float(wirbel_zahl) - 1.001);
		int i = int(u);
		float f = u - float(i);
		vec3 l = vec3(q.xy, q.z - wirbel_start - float(i) * wirbel_schritt);
		q = mix(wirbel_ort[i].xyz + drehen(wirbel_dreh[i], l), wirbel_ort[i + 1].xyz + drehen(wirbel_dreh[i + 1], l - vec3(0.0, 0.0, wirbel_schritt)), f);
		vec4 b = normalize(mix(wirbel_dreh[i], wirbel_dreh[i + 1], f));
		nq = drehen(b, nq);
		dreh = vec4(b.w * dreh.xyz + dreh.w * b.xyz + cross(b.xyz, dreh.xyz), b.w * dreh.w - dot(b.xyz, dreh.xyz));
	}
	VERTEX = q;
	NORMAL = nq;
	vec3 ax = achse_x;
	vec3 ay = achse_y;
	vec3 az = achse_z;
	mat3 lage = mat3(ax, ay, az);
	achse_x = lage * drehen(dreh, vec3(1.0, 0.0, 0.0));
	achse_y = lage * drehen(dreh, vec3(0.0, 1.0, 0.0));
	achse_z = lage * drehen(dreh, vec3(0.0, 0.0, 1.0));
	welt = (MODEL_MATRIX * vec4(q, 1.0)).xyz;
#elif defined(LEBENDIG)
	vec3 d = VERTEX - MODEL_MATRIX[3].xyz;
	float g = pow(m.x * m.y * m.z, 1.0 / 3.0);
	ort = vec3(dot(d, achse_x) / m.x, dot(d, achse_y) / m.y, dot(d, achse_z) / m.z) * g;
	quer = vec3(dot(NORMAL, achse_x), dot(NORMAL, achse_y), dot(NORMAL, achse_z));
	VERTEX = bewegen(VERTEX, MODEL_MATRIX[3].xyz, achse_y, g);
	welt = VERTEX;
#else
	ort = VERTEX * pow(m.x * m.y * m.z, 1.0 / 3.0);
	quer = NORMAL;
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#endif
}

void fragment() {
#ifdef WAL
	int s = fest > 0.5 && stoff != 11 && stoff != 15 ? 2 : stoff;
#else
	int s = stoff;
#endif
	vec4 ob = OBERFLAECHE[s];
	vec4 re = RELIEF[s];
	vec4 li = LICHT[s];
	float weit = length(VERTEX);
#ifdef LEBENDIG
	if (fade > 0.0) {
		float raster = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (smoothstep(fade * 0.45, fade, weit) < raster) { discard; }
	}
#endif
	vec3 n = normalize(quer + vec3(0.0, 1e-5, 0.0));
	vec3 blick_w = normalize(CAMERA_POSITION_WORLD - welt);
	vec3 blick = vec3(dot(blick_w, achse_x), dot(blick_w, achse_y), dot(blick_w, achse_z));
	float ao = form.x;
	float dick = form.z;

	// Feine Struktur aus zwei Richtungen; in der Ferne entfällt sie
	vec3 p = ort * re.x;
	if (s == 12) { // Sandrippeln: breit und geschwungen, eng und gerade sähe der Grund gestrickt aus
		p.xz += 0.16 * vec2(sin(ort.z * 0.21 + sin(ort.x * 0.13) * 1.6), sin(ort.x * 0.17 + sin(ort.z * 0.11) * 1.9)) + 0.03 * sin(ort.zx * 0.9);
	}
	vec3 dx = dFdx(p);
	vec3 dy = dFdy(p);
	float nah = 1.0 - smoothstep(38.0, 75.0, weit);
	float hoch = 0.6;
	float zusatz = 0.5;
	vec3 hang = vec3(0.0);
	vec3 an = abs(n);
	ivec3 ma = (an.x > an.y && an.x > an.z) ? ivec3(0, 1, 2) : (an.y > an.z) ? ivec3(1, 2, 0) : ivec3(2, 0, 1);
	ivec3 mi = (an.x < an.y && an.x < an.z) ? ivec3(0, 1, 2) : (an.y < an.z) ? ivec3(1, 2, 0) : ivec3(2, 0, 1);
	ivec3 me = ivec3(3) - mi - ma;
	if (nah > 0.0) {
		vec4 a = textureGrad(struktur, vec3(p[ma.y], p[ma.z], float(s)), vec2(dx[ma.y], dx[ma.z]), vec2(dy[ma.y], dy[ma.z]));
		vec4 b = textureGrad(struktur, vec3(p[me.y], p[me.z], float(s)), vec2(dx[me.y], dx[me.z]), vec2(dy[me.y], dy[me.z]));
		if (s == 4 || s == 5) { // Gebackenes auf großen Flächen: eine zweite, gedrehte Lage bricht die Wiederholung auf. Etwa gleich groß, sonst wird es matschig
			const mat2 DREH = mat2(vec2(0.62, 0.55), vec2(-0.55, 0.62));
			vec4 c = textureGrad(struktur, vec3(DREH * vec2(p[ma.y], p[ma.z]) + 0.37, float(s)), DREH * vec2(dx[ma.y], dx[ma.z]), DREH * vec2(dy[ma.y], dy[ma.z]));
			c.rg = (c.rg * 2.0 - 1.0) * DREH * 0.6 + 0.5; // Steigung zurückdrehen
			float t = sin(ort.x * 0.83 + sin(ort.y * 0.9 + ort.z * 0.37) * 1.7) + sin(ort.z * 0.71 + sin(ort.x * 0.53 - ort.y * 0.61) * 1.9);
			t = smoothstep(0.25, 0.75, 0.5 + t * 0.5 + (c.b - a.b) * 0.7);
			a = mix(a, c, t);
		}
		vec2 w = clamp((vec2(an[ma.x], an[me.x]) - 0.5773) / 0.4227, 0.0, 1.0);
		w = pow(w, vec2(0.7)) + vec2(1e-4, 0.0);
		w /= w.x + w.y;
		hang[ma.y] += (a.r * 2.0 - 1.0) * w.x;
		hang[ma.z] += (a.g * 2.0 - 1.0) * w.x;
		hang[me.y] += (b.r * 2.0 - 1.0) * w.y;
		hang[me.z] += (b.g * 2.0 - 1.0) * w.y;
		hoch = mix(hoch, a.b * w.x + b.b * w.y, nah);
		zusatz = mix(zusatz, a.a * w.x + b.a * w.y, nah);
	}
#ifdef WAL
	hang *= 0.45; // riesiges Tier: Haut glatter als bei Kleinkram
#endif
	hang *= re.y * nah;
	vec3 nd = normalize(n - (hang - dot(hang, n) * n));

	// Farbe: Flecken, Poren, Röstung, Kanten, Rillen
	vec3 col = farbe;
#ifdef WAL
	vec3 fest_farbe = starr_farbe * mix(0.72, 1.06, dot(col, vec3(0.3, 0.55, 0.15))); // Muster bleibt als Ton lesbar
	float oben = (achse_x * n.x + achse_y * n.y + achse_z * n.z).y;
	fest_farbe = mix(fest_farbe, vec3(1.0, 0.97, 0.93), smoothstep(-0.1, 0.75, oben) * 0.75); // Zuckerschnee auf allem, was nach oben zeigt
	col = mix(col, fest_farbe, fest * 0.95);
#endif
	float fleck = sin(ort.x * 1.3 + sin(ort.z * 1.7) * 1.2) * sin(ort.y * 1.5 + sin(ort.x * 0.9 + ort.z * 0.6) * 1.4);
	col *= 1.0 + fleck * (s >= 4 && s <= 6 ? 0.1 : 0.045);
	float bunt = s == 4 ? 1.0 - smoothstep(0.2, 0.5, (farbe.g - farbe.b) / max(farbe.g, 0.01)) : 0.0; // gefärbter Biskuit: Poren im eigenen Ton, braune sähen wie Granit aus
	vec3 pore = mix(TIEF[s], vec3(0.74, 0.66, 0.72), bunt);
	col *= mix(vec3(1.0), mix(pore, vec3(1.05), smoothstep(0.05, 0.7, hoch)), re.z);
	if (s >= 4 && s <= 6) { // Gebackenes: ungleichmäßig gebräunt
		col *= mix(mix(vec3(0.80, 0.62, 0.45), vec3(0.92, 0.88, 0.92), bunt), vec3(1.08, 1.07, 1.05), smoothstep(0.15, 0.7, zusatz));
	}
	float kante = s == 8 ? smoothstep(0.35, 0.8, form.y) : smoothstep(0.1, 0.65, form.y);
	float rille = smoothstep(0.0, -0.55, form.y);
	col = mix(col, col * 1.25 + vec3(0.10, 0.095, 0.08), kante * re.w);
	col *= mix(vec3(1.0), mix(TIEF[s], vec3(0.9), 0.35), rille * 0.6);

	float rau = ob.x;
	float glanz = ob.y;
	float lack = ob.z;
	float facing = clamp(dot(nd, blick), 0.0, 1.0);
	float rand = pow(1.0 - facing, 3.0);
	vec3 leucht = vec3(0.0);
	vec3 satt = col * col * 0.55 + col * 0.45; // tiefer Ton dort, wo viel Stoff ist

	if (s == 1 || s == 2 || s == 9) { // Gummi, Karamell: innen satter, am dünnen Rand heller
		col = mix(col * 1.08, satt, dick * (0.35 + 0.45 * facing));
		leucht += col * (1.0 - dick) * 0.10 + col * rand * 0.18;
		if (s != 2) { col += col * zusatz * 0.12 * facing; } // Bläschen
	} else if (s == 8) { // Kandis: klar. Gebrochener Blick, dahinter Facetten, die beim Bewegen aufleuchten
		vec3 r = refract(-blick, nd, 0.66);
		vec3 q = (ort + r * (0.08 + 0.5 * dick)) * 0.5;
		float id = textureGrad(struktur, vec3(q[ma.y], q[ma.z], 8.0), vec2(dx[ma.y], dx[ma.z]) * 1.5, vec2(dy[ma.y], dy[ma.z]) * 1.5).a;
		float blitz = abs(fract(id * 4.0 + dot(r, vec3(0.9, 1.3, 0.7))) * 2.0 - 1.0);
		vec3 rw = achse_x * r.x + achse_y * r.y + achse_z * r.z;
		float himmel = smoothstep(-0.95, 0.5, rw.y + n.y * 0.5); // von oben fällt Licht hinein
		float bund = pow(clamp(dot(rw, sonne_richtung), 0.0, 1.0), 4.0);
		vec3 tief = pow(max(col, 0.0), vec3(1.7)) * mix(0.95, 0.7, dick); // im Dicken satt, im Dünnen hell und gelblich
		vec3 hell = pow(max(col, 0.0), vec3(0.85)) * 1.3;
		vec3 innen = mix(tief, hell, clamp(himmel * 0.55 + blitz * blitz * 0.28 + (1.0 - dick) * 0.25, 0.0, 1.0));
		leucht += innen * (0.55 + bund * 0.8) * mix(0.3, 1.0, ao);
		col = mix(innen * 0.5, vec3(1.0), rand * 0.25);
	} else if (s == 3) { // Sahne: warm in den Schatten
		leucht += col * vec3(0.13, 0.095, 0.05) * mix(0.5, 1.0, ao);
	} else if (s == 10) {
		leucht += col * vec3(0.16, 0.09, 0.03) * ao;
	} else if (s == 15) {
		leucht += col * 1.6;
		col *= 0.4;
	}
	funkel = 0.0;
	if (li.z > 0.0 && weit < 45.0) { // Glitzer: jedes Korn blitzt bei einem anderen Blickwinkel
		float f = sin(zusatz * 91.0 + dot(blick_w, vec3(37.0, 23.0, 31.0)) + hang.x * 5.0);
		funkel = smoothstep(0.955, 1.0, f) * li.z * (1.0 - smoothstep(12.0, 45.0, weit)) * (s == 8 ? 0.15 : 0.7);
	}

	// Nasser Saum über der Wasserlinie, Lichtlinien darunter
	vec3 nw = normalize(achse_x * nd.x + achse_y * nd.y + achse_z * nd.z);
	if (wasser_klar > 0.01) {
		float ueber = welt.y - wasser_hoehe + fleck * 0.08;
		float nass = smoothstep(0.55, 0.15, ueber) * wasser_klar;
		if (ueber > -0.3) {
			col *= mix(1.0, 0.72, nass);
			rau = mix(rau, 0.12, nass * 0.8);
		}
#ifdef RIFF // große Wände in Becken und Schlucht: Lichtlinien auch auf der Seite, die von der Sonne abgewandt ist, und jede Kante hat eine helle Flanke
		float unter = smoothstep(-0.2, 1.2, -ueber) * wasser_klar;
		float flanke = 0.5 + 0.5 * dot(nw, vec3(0.66, 0.62, 0.42));
		leucht += col * kaustik(welt, sonne_richtung) * max(dot(nw, sonne_richtung), 0.85) * mix(0.4, 1.0, ao);
		leucht += col * (flanke * flanke * 0.75 * exp(ueber * 0.06) + 0.08) * unter * mix(0.3, 1.0, ao) * (s == 3 ? 0.35 : 0.85); // Sahne ist schon hell genug
		col *= mix(1.0, 0.62 + 0.5 * flanke, unter);
#else
		leucht += col * kaustik(welt, nw) * mix(0.4, 1.0, ao);
#endif
	}

	vec3 streu = pow(vec3(max(ao, 0.03)), vec3(1.0) - clamp(col, 0.0, 1.0) * 0.55); // Ritzen dunkeln farbig ab statt grau
	ALBEDO = mix(col * mix(vec3(1.0), streu, 0.55), vec3(1.0), flash);
	AO = ao;
	ROUGHNESS = clamp(rau + (0.5 - hoch) * 0.12 + (1.0 - nah) * 0.05, 0.04, 1.0);
	SPECULAR = glanz * mix(0.35, 1.0, ao);
	METALLIC = s == 10 ? 1.0 : 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	leucht += col * abglanz.rgb * pow(clamp(0.5 - 0.5 * nw.y, 0.0, 1.0), 2.0) * ao;
	EMISSION = leucht + col * glow * (0.25 + rand * 0.6) + col * rand * 0.06 * ao + vec3(flash);
#ifdef WAL
	EMISSION += vec3(1.0, 0.86, 0.55) * naht * 1.6 + col * fest * 0.14 * ao;
#endif
	fuers_licht = vec4(lack * mix(0.4, 1.0, ao), ob.w, li.x, li.y * (1.0 - dick * 0.72) * mix(0.4, 1.0, ao));
	kern_farbe = mix(sqrt(max(col, 0.0)), vec3(1.0), 0.15);
}

float ggx(float nh, float r) {
	float a = r * r;
	float d = nh * nh * (a * a - 1.0) + 1.0;
	return a * a / (PI * d * d);
}

void light() {
	vec3 h = normalize(LIGHT + VIEW);
	float nl = dot(NORMAL, LIGHT);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float lh = clamp(dot(LIGHT, h), 0.0, 1.0);
	float vorn = clamp(nl, 0.0, 1.0);
	float w = fuers_licht.z;
	// Weicher Schatten: Licht kriecht farbig über die Schattengrenze
	float um = clamp((nl + w) / ((1.0 + w) * (1.0 + w)), 0.0, 1.0);
	vec3 licht = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += licht * ATTENUATION * mix(vec3(um), vec3(vorn), 0.35);
	DIFFUSE_LIGHT += licht * kern_farbe * (um - vorn) * w * (LIGHT_IS_DIRECTIONAL ? mix(ATTENUATION, 1.0, 0.5) : ATTENUATION);
	// Durchleuchten: Gegenlicht scheint durch Gummi, Kandis, Karamell
	if (fuers_licht.w > 0.01) {
		float gegen = pow(clamp(dot(VIEW, -normalize(LIGHT + NORMAL * 0.45)), 0.0, 1.0), 3.0);
		float hinten = clamp(0.35 - nl * 0.5, 0.0, 1.0);
		float da = LIGHT_IS_DIRECTIONAL ? mix(ATTENUATION, 1.0, 0.55) : ATTENUATION;
		DIFFUSE_LIGHT += licht * kern_farbe * (gegen * 1.7 + hinten * 0.75) * fuers_licht.w * da;
	}
	float f0 = 0.16 * SPECULAR_AMOUNT * SPECULAR_AMOUNT;
	float fr = pow(1.0 - lh, 5.0);
	vec3 f = mix(vec3(f0), ALBEDO, METALLIC) + (1.0 - f0) * fr;
	float vis = 0.25 / max(lh * lh * (ROUGHNESS + 0.5), 0.05);
	vec3 glanz = f * min(ggx(nh, max(ROUGHNESS, 0.06)), 60.0) * vis;
	glanz += (0.04 + 0.96 * fr) * fuers_licht.x * min(ggx(nh, max(fuers_licht.y, 0.055)), 60.0) * 0.25 / max(lh * lh, 0.1);
	SPECULAR_LIGHT += LIGHT_COLOR * funkel * vorn * ATTENUATION;
	SPECULAR_LIGHT += min(glanz * vorn * ATTENUATION, vec3(6.0)) * LIGHT_COLOR;
}
