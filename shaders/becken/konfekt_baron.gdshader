shader_type spatial;
// Wie konfekt.gdshader, dazu Baron Blubber: Aufblasen, Falten, Maul, Flossen, bewegliche Teile und das
// Erstarren (scripts/becken/baron.gd). Erstarren und weiche Achsen kommen aus dem Teil WAL von konfekt.gdshaderinc.
#define WAL

const float R = 3.0; // Halbmesser im Netz, wie in tools/baecker/modelle/baron.cs
const vec3 MAUL = vec3(0.0, -0.6, 0.85); // x, y der Mitte, Halbmesser des Lippenrings im Netz
const float LIPPE = 0.32; // Dicke der Lippen im Netz

uniform bool leib = false; // true = Körper, false = Teile, deren Nummer in UV.x steht
uniform float prall = 0.0; // -1 schlaff, 0 normal, 1 prall
uniform vec4 maul_form = vec4(0.62, 0.26, 0.0, 0.0); // halbe Breite, halbe Höhe der Lippenlinie, Mundwinkel hoch, vorgestülpt
uniform vec4 maul_lage = vec4(-0.75, 0.9, 0.0, 0.0); // Höhe der Mitte, Lippendicke, schief, Zittern
uniform vec4 auge = vec4(1.06, 1.05, -2.35, 0.95); // Mitte des Auges bei +X, Halbmesser: dort wölbt sich die Haut
uniform float backen = 0.0; // aufgeblasene Backen
uniform vec4 flossen = vec4(1.0, 0.0, 0.0, 0.0); // Größe gegen den Körper, Schlag rechts, Schlag links, Schwanz
uniform vec4 teile[84]; // je Teil drei Zeilen einer 3x4-Matrix

vec3 kippen(vec3 v, vec3 a, float w) {
	return v * cos(w) + cross(a, v) * sin(w) + a * dot(a, v) * (1.0 - cos(w));
}

float vorn(vec2 v) {
	return -sqrt(max(R * R - dot(v, v), 0.8));
}

// Zieht den kreisrund gebackenen Lippenring auf die gewünschte Form, die Haut ringsum gibt nach.
vec3 mund(vec3 p) {
	vec2 v = p.xy - MAUL.xy;
	float rho = length(v);
	float d = rho - MAUL.z;
	if (p.z > -0.7 || d > LIPPE + 1.4) {
		return p;
	}
	vec2 r = v / max(rho, 1e-4);
	float dick = maul_lage.y;
	vec2 mitte = vec2(0.0, maul_lage.x + maul_form.z * 0.35);
	vec2 linie = mitte + vec2(r.x * maul_form.x, r.y * maul_form.y + (r.x * r.x - 0.35) * maul_form.z + r.x * maul_lage.z + sin(r.x * 7.0 + 1.0) * maul_lage.w);
	vec2 n = normalize(vec2(r.x * max(maul_form.y, 0.06), r.y * maul_form.x) + 1e-5);
	vec2 z;
	float mit = 1.0;
	if (d < -LIPPE) {
		z = mix(mitte, linie - n * LIPPE * dick, rho / (MAUL.z - LIPPE));
	} else if (d < LIPPE) {
		z = linie + n * d * dick;
	} else {
		mit = 1.0 - smoothstep(0.0, 1.4, d - LIPPE);
		z = p.xy + (linie + n * LIPPE * dick - MAUL.xy - r * (MAUL.z + LIPPE)) * mit;
	}
	float tief = p.z + vorn(z) - vorn(p.xy) - maul_form.w * mit * mit;
	return vec3(z, tief);
}

// Grundform des Körpers. Gleiche Rechnung (ohne Falten) wie _skin() in baron.gd.
vec3 haut(vec3 p) {
	float y = p.y / R;
	float s = max(-prall, 0.0);
	float birne = (0.05 + 0.2 * s) * (1.0 - clamp(prall, 0.0, 1.0));
	float g = 1.0 + birne * (smoothstep(0.45, -0.6, y) - 0.7 * smoothstep(0.0, 1.0, y));
	if (s > 0.0) { // Falten: Rollen am Bauch, Raffungen unter dem Hut, nicht im Gesicht
		float w = atan(p.x, -p.z);
		float gesicht = smoothstep(0.45, 0.7, -p.z / R) * smoothstep(-0.55, -0.42, y);
		float rolle = sin(y * 10.0 + sin(w * 3.0) * 0.4 + 0.6);
		float raff = sin(w * 5.0 + sin(y * 6.0) * 0.5);
		g -= s * (1.0 - gesicht) * (0.15 * exp(-rolle * rolle * 5.0) * smoothstep(0.3, -0.05, y) + 0.11 * exp(-raff * raff * 3.0) * smoothstep(0.1, 0.4, y) * smoothstep(0.85, 0.6, y));
	}
	return vec3(p.x * g, p.y * (1.0 - 0.2 * s) - 0.12 * s, p.z * g);
}

vec3 koerper(vec3 p) {
	// Anhänge: was außerhalb der Kugel liegt, wird um seine Wurzel verkleinert und geschlagen
	float weit = length(p);
	if (weit > R + 0.02 && p.z > -1.4) {
		vec3 a;
		vec3 q;
		if (p.y > 2.7 && abs(p.z) < 0.7) { // Haar
			a = vec3(0.0, 2.97, 0.0);
			q = p - a;
		} else if (abs(p.x) > 1.9) {
			a = vec3(2.92 * sign(p.x), -0.35, 0.45);
			q = kippen(p - a, vec3(0.0, 0.35, 0.94), sign(p.x) * (p.x > 0.0 ? flossen.y : flossen.z) * smoothstep(0.0, 1.0, abs(p.x) - 2.8));
		} else if (p.y > 1.0) {
			a = normalize(vec3(0.0, 0.7, 0.7)) * 2.95;
			q = p - a;
			q.x += flossen.w * 0.25 * dot(q, q);
		} else {
			a = vec3(0.0, 0.1, 2.95);
			q = kippen(p - a, vec3(0.0, 1.0, 0.0), flossen.w * smoothstep(-0.1, 1.8, p.z - 2.95));
		}
		float flach = smoothstep(0.65, 0.85, length(p / weit * R - a)) * (1.0 - smoothstep(R + 0.15, R + 0.25, weit)); // Streusel bleiben, wo sie sind
		p = mix(p, a + q * flossen.x, smoothstep(R + 0.02, R + 0.3, weit) * (1.0 - flach));
	} else if (p.z < 0.0) {
		p = mund(p);
		vec3 n = normalize(p);
		vec3 e = vec3(abs(p.x), p.yz) - auge.xyz;
		p += n * 0.3 * auge.w * smoothstep(1.75, 0.8, length(e) / auge.w); // Augenwulst
		vec3 b = vec3(abs(p.x), p.yz) - vec3(1.75, -0.65, -2.35);
		p += n * 0.42 * backen * exp(-dot(b, b) * 1.1);
	}
	return haut(p);
}

// Wird über INSTANCE_CUSTOM in vertex() von konfekt.gdshaderinc eingeklinkt (dort steht es genau einmal, vor
// allem, was VERTEX liest). Liefert Null, damit die Farbe weiter aus tint kommt.
vec4 verformen(inout vec3 v, inout vec3 n, float nr) {
	if (leib) {
		vec3 t = normalize(cross(n, abs(n.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
		vec3 b = cross(n, t);
		vec3 q = koerper(v);
		vec3 m = cross(koerper(v + t * 0.012) - q, koerper(v + b * 0.012) - q);
		v = q;
		n = dot(m, m) > 1e-14 ? normalize(m) : n;
	} else {
		int i = int(nr + 0.5) * 3;
		vec4 p = vec4(v, 1.0);
		v = vec3(dot(teile[i], p), dot(teile[i + 1], p), dot(teile[i + 2], p));
		n = normalize(vec3(dot(teile[i].xyz, n), dot(teile[i + 1].xyz, n), dot(teile[i + 2].xyz, n)));
	}
	return vec4(0.0);
}

#define INSTANCE_CUSTOM verformen(VERTEX, NORMAL, UV.x)
#include "konfekt.gdshaderinc"
