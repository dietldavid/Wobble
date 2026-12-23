shader_type spatial;
// LED-Gesicht. mood wie PlayerVisual.Mood: 0 ruhig, 1 fröhlich, 2 Sterne, 3 Schreck, 4 entschlossen, 5 schwindlig

uniform vec3 eye_color : source_color = vec3(0.15, 1.0, 0.8);
uniform vec3 star_color : source_color = vec3(1.0, 0.75, 0.15);
uniform int mood = 0;
uniform vec2 look = vec2(0.0);
uniform float lid = 0.0;

float disc(vec2 p, vec2 r) {
	return smoothstep(1.0, 0.82, length(p / r));
}

float star(vec2 p, float r) {
	float a = atan(p.x, -p.y);
	float k = 0.68 + 0.32 * cos(a * 5.0);
	return smoothstep(r, r * 0.85, length(p) / k);
}

float cross_eye(vec2 p, float r) {
	float line = min(abs(p.x + p.y), abs(p.x - p.y));
	return smoothstep(0.03, 0.018, line) * step(max(abs(p.x), abs(p.y)), r);
}

void fragment() {
	// Augen links und rechts der Mitte; u = 0.5 ist vorne (siehe player_visual.gd).
	vec2 p = (UV - vec2(0.5)) * vec2(2.0, 1.0);
	p -= vec2(-look.x * 0.06, -look.y * 0.05);
	float side = sign(p.x);
	p.x = abs(p.x) - 0.15;
	float eye = disc(p, vec2(0.075, 0.112));
	vec3 tint = eye_color;
	if (mood == 1) {
		vec2 q = p - vec2(0.0, 0.03);
		eye = smoothstep(0.024, 0.012, abs(length(q) - 0.07)) * step(q.y, 0.0);
	} else if (mood == 2) {
		eye = star(p, 0.115);
		tint = star_color;
	} else if (mood == 3) {
		eye = disc(p, vec2(0.105, 0.135)) - disc(p, vec2(0.04, 0.05));
	} else if (mood == 4) {
		eye = disc(p, vec2(0.085, 0.1)) * step(-0.028 - p.x * 0.55, p.y);
	} else if (mood == 5) {
		eye = cross_eye(p, 0.07);
	}
	if (lid > 0.5 && mood == 0) {
		eye = disc(p, vec2(0.08, 0.016));
	}
	float led = 0.75 + 0.25 * step(0.25, fract(UV.y * 90.0));
	ALBEDO = vec3(0.01, 0.012, 0.03);
	ROUGHNESS = 0.05;
	CLEARCOAT = 1.0;
	EMISSION = tint * eye * led * 2.0;
}
