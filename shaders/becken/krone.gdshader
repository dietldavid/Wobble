shader_type spatial;
render_mode cull_disabled;
// Die Wasserkrone, solange sie flüssig ist: klare Limonade mit laufenden Wellen, dunkler Kern, heller Rand,
// Schaum auf den Kuppen. Fest wird sie zu Karamell (konfekt.gdshader).
uniform float boden = 40.0; // Höhe des Meeres

varying vec3 welt;
varying vec3 hoch;

float rausch(vec3 p) {
	return sin(p.x * 1.7 + sin(p.y * 1.3 + p.z) * 1.4) * sin(p.z * 1.9 + sin(p.x * 1.1 - p.y * 0.7) * 1.3);
}

void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	hoch = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 p = welt * vec3(1.0, 0.55, 1.0) + vec3(0.0, TIME * 2.2, 0.0); // das Wasser läuft herunter
	float h = rausch(p) + 0.5 * rausch(p * 2.3 + 4.0);
	vec3 g = vec3(rausch(p + vec3(0.08, 0.0, 0.0)) - rausch(p), rausch(p + vec3(0.0, 0.08, 0.0)) - rausch(p), rausch(p + vec3(0.0, 0.0, 0.08)) - rausch(p)) * 3.2;
	n = normalize(n - (VIEW_MATRIX * vec4(g, 0.0)).xyz * 0.55);
	NORMAL = n;
	float zu = clamp(dot(n, VIEW), 0.0, 1.0);
	float rand = pow(1.0 - zu, 2.2);
	float oben = smoothstep(0.0, 11.0, welt.y - boden);
	vec3 kern = mix(vec3(0.52, 0.05, 0.20), vec3(0.88, 0.20, 0.30), oben);
	vec3 hell = mix(vec3(1.0, 0.42, 0.42), vec3(1.0, 0.74, 0.55), oben);
	vec3 col = mix(kern, hell, clamp(rand * 0.9 + h * 0.16 + 0.12, 0.0, 1.0));
	float schaum = smoothstep(0.62, 0.95, hoch.y + h * 0.16) * (FRONT_FACING ? 1.0 : 0.0);
	schaum = max(schaum * 0.55, smoothstep(1.3, 0.1, welt.y - boden + h * 0.35) * 0.8); // Kuppen und Fuß
	col = mix(col, vec3(1.0, 0.93, 0.92), schaum);
	ALBEDO = col;
	ROUGHNESS = mix(0.06, 0.45, schaum);
	SPECULAR = 0.65;
	CLEARCOAT = 1.0 - schaum;
	CLEARCOAT_ROUGHNESS = 0.03;
	BACKLIGHT = hell * 0.5;
	EMISSION = col * (0.10 + rand * 0.30);
}
