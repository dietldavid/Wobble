// Zuckerglitzer: runde Kristalle, die je nach Blickwinkel aufblitzen.
float sugar_hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

// p = Ort, v = Blickrichtung (Welt), d = Abstand zur Kamera
float sugar(vec3 p, vec3 v, float d) {
	float sum = 0.0;
	float size = 11.0;
	for (int i = 0; i < 2; i++) {
		vec3 q = p * size;
		vec3 c = floor(q);
		vec3 r = vec3(sugar_hash(c), sugar_hash(c + 17.3), sugar_hash(c + 41.7));
		float spot = smoothstep(0.2, 0.05, length(fract(q) - 0.25 - r * 0.5));
		vec3 n = normalize(r * 2.0 - 1.0);
		float flash = pow(abs(dot(n, v)), 24.0);
		sum += spot * (flash * 2.2 + 0.05) * smoothstep(420.0 / size, 90.0 / size, d);
		size *= 1.9;
	}
	return sum;
}
