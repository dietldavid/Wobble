shader_type spatial;
// Lackierte Süßigkeiten und Figuren. Farbe aus den Vertexfarben, Alpha 0 = tint.
#include "wave.gdshaderinc"
#include "sugar.gdshaderinc"

instance uniform vec3 tint : source_color = vec3(1.0);
instance uniform float rough = 0.28;
instance uniform float coat = 0.8;
instance uniform float sugar_amount = 0.0;
instance uniform float glow = 0.0; // durchscheinend, z. B. Fruchtgummi
instance uniform float flash = 0.0; // Treffer
instance uniform float kante = 0.0; // helles Kantenlicht von oben, löst Figuren vom Hintergrund
instance uniform vec2 sway = vec2(0.0); // Auslenkung der Spitze in Metern (lokal)
instance uniform float tall = 2.0;
instance uniform float on_wave = 0.0; // reitet auf den Wellen der Insel
instance uniform float base_y = 0.0;

varying vec3 at;

void vertex() {
	float k = clamp(VERTEX.y / tall, 0.0, 1.5);
	VERTEX.xz += sway * k * k;
	if (on_wave > 0.0) {
		vec3 o = MODEL_MATRIX[3].xyz;
		float e = 0.3;
		float h = wave_idle(o.xz) + wave_lift(o.xz, base_y);
		vec2 slope = vec2(wave_lift(o.xz + vec2(e, 0.0), base_y), wave_lift(o.xz + vec2(0.0, e), base_y));
		slope = (slope - wave_lift(o.xz, base_y)) / e;
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		w.xz -= slope * (w.y - o.y) * 0.5 * on_wave;
		w.y += h * on_wave;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	}
	at = VERTEX;
}

void fragment() {
	vec3 col = mix(tint, pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2)), clamp(COLOR.a, 0.0, 1.0));
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - facing, 3.0);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	ALBEDO = mix(col, vec3(1.0), flash);
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.06;
	RIM = 0.3;
	RIM_TINT = 0.6;
	BACKLIGHT = col * glow;
	EMISSION = col * (edge * 0.12 + glow * (0.12 + edge * 0.5)) + vec3(flash);
	if (kante > 0.0) {
		float oben = smoothstep(-0.35, 0.75, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
		EMISSION += vec3(1.0, 0.95, 0.86) * kante * oben * pow(1.0 - facing, 2.6);
	}
	if (sugar_amount > 0.0) {
		EMISSION += vec3(1.0, 0.97, 0.9) * sugar(at * 1.6, wv, length(VERTEX)) * sugar_amount;
	}
}
