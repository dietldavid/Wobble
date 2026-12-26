shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Rechnet die Höhe der Wogen für ein Raster von Weltpunkten aus (Test "raum_kipp-wogenformel").
#include "../shaders/swell.gdshaderinc"
uniform vec2 area = vec2(40.0);

void fragment() {
	COLOR = vec4(swell_lift((UV - 0.5) * area), 0.25, 0.75, 1.0);
}
