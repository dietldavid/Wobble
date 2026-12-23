shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Zuckergras und Streusel: reiten auf den Wellen und biegen sich vor Klecks weg.
#include "wave.gdshaderinc"

uniform float base_y = 0.0;
uniform vec3 feet = vec3(0.0, -999.0, 0.0);
uniform float bend = 1.0; // 0 = liegender Streusel

varying vec3 tone;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = UV.y;
	float e = 0.25;
	float l0 = wave_lift(o.xz, base_y);
	vec2 slope = (vec2(wave_lift(o.xz + vec2(e, 0.0), base_y), wave_lift(o.xz + vec2(0.0, e), base_y)) - l0) / e;
	float wind = sin(o.x * 0.7 + o.z * 0.4 + wave_time * 2.1) * 0.06 + sin(o.x * 2.3 + wave_time * 3.7) * 0.02;
	vec2 away = o.xz - feet.xz;
	float d = length(away);
	float push = smoothstep(1.3, 0.2, d) * smoothstep(1.6, 0.2, abs(o.y + l0 - feet.y));
	vec2 lean = away / max(d, 0.05) * push * 0.42 - slope * 0.32 + vec2(wind, wind * 0.4);
	w.xz += lean * k * k * bend;
	w.y -= dot(lean, lean) * 0.9 * k * k * bend + push * 0.05 * (1.0 - bend);
	w.y += wave_idle(o.xz) + l0;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = mix(NORMAL, normalize(inverse(mat3(MODEL_MATRIX)) * vec3(-slope.x, 1.0, -slope.y)), 0.75 * bend);
	tone = pow(INSTANCE_CUSTOM.rgb, vec3(2.2)) * mix(0.5, 1.25, k * bend + (1.0 - bend) * 0.7);
}

void fragment() {
	ALBEDO = tone;
	ROUGHNESS = 0.35;
	SPECULAR = 0.4;
	BACKLIGHT = tone * 0.6;
	EMISSION = tone * 0.08;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
