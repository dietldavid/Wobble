shader_type canvas_item;
// Runde Blende beim Szenenwechsel.
uniform float open = 1.0;
uniform vec4 color : source_color = vec4(0.42, 0.03, 0.17, 1.0);

void fragment() {
	vec2 p = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float a = atan(p.y, p.x);
	float r = open * open * 1.25 * (1.0 + 0.04 * cos(a * 14.0));
	COLOR = color;
	COLOR.a = open >= 0.999 ? 0.0 : smoothstep(r - 0.004, r + 0.004, length(p));
}
