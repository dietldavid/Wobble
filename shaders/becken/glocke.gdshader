shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, shadows_disabled;
// Glas der Taucherglocke: fast unsichtbar in der Mitte, Regenbogenfilm am Rand, zwei Fensterglanzlichter.
uniform vec3 tone : source_color = vec3(0.6, 0.95, 1.0);
uniform float schwung = 0.0; // wie stark die Glocke gerade schwingt
varying vec3 ort;

void vertex() {
	ort = VERTEX;
	VERTEX.xz *= 1.0 + schwung * 0.16 * sin(VERTEX.y * 3.0 + 1.2);
	VERTEX.y *= 1.0 - schwung * 0.1;
}

void fragment() {
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - face, 2.4);
	vec3 film = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + edge * 6.0 + ort.y * 2.0 + TIME * 0.5);
	vec2 n = NORMAL.xy; // im Bild: oben links ein gebogenes Fenster, unten rechts ein Gegenlicht
	float r = length(n);
	float w = atan(n.y, n.x);
	float fenster = smoothstep(0.02, 0.0, abs(r - 0.72) - 0.055) * smoothstep(0.03, 0.0, abs(w - 2.35) - 0.42);
	fenster += smoothstep(0.02, 0.0, abs(r - 0.72) - 0.04) * smoothstep(0.03, 0.0, abs(w - 1.62) - 0.09);
	float gegen = smoothstep(0.05, 0.0, abs(r - 0.86) - 0.02) * smoothstep(0.5, 0.0, abs(w + 0.75));
	ALBEDO = mix(tone, film, 0.45 * edge);
	ALPHA = clamp(0.045 + edge * 0.7 + fenster * 0.75 + gegen * 0.4, 0.0, 0.95);
	ROUGHNESS = 0.04;
	SPECULAR = 0.7;
	EMISSION = tone * edge * 0.35 + vec3(1.0) * (fenster * 0.75 + gegen * 0.35);
}
