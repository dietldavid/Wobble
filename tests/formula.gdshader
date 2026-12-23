shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Rechnet die Wellenhöhe für ein Raster von Weltpunkten aus (Test "formel").
#include "../shaders/wave.gdshaderinc"

uniform float base_y = 0.0;
uniform vec2 area = vec2(40.0);

void fragment() {
	vec2 p = (UV - 0.5) * area;
	COLOR = vec4(wave_idle(p) + wave_lift(p, base_y) + 1.0, 0.25, 0.75, 1.0);
}
