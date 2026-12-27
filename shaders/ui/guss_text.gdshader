shader_type canvas_item;
// Glasierte Schrift: oben hell, unten satt, ab und zu läuft ein Glanz darüber. Der Rand bleibt, wie er ist.
uniform float hoehe = 90.0;
uniform vec4 unten : source_color = vec4(1.0, 0.5, 0.08, 1.0);
uniform float glanz = 1.0;
varying vec2 ort;
varying flat vec4 grund;

void vertex() {
	ort = VERTEX;
	grund = COLOR;
}

void fragment() {
	float schrift = smoothstep(0.45, 0.7, grund.r); // der Rand ist dunkel
	float y = clamp(ort.y / hoehe, 0.0, 1.0);
	vec3 f = mix(mix(vec3(1.0, 0.97, 0.75), grund.rgb, smoothstep(0.2, 0.5, y)), unten.rgb, smoothstep(0.5, 0.92, y));
	float lauf = ort.x + ort.y * 0.5 - fract(TIME * 0.35) * 2400.0 + 200.0;
	f = mix(f, vec3(1.0), smoothstep(26.0, 0.0, abs(lauf)) * 0.8 * glanz);
	COLOR.rgb = mix(COLOR.rgb, f, schrift);
}
