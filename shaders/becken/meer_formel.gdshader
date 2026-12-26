shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Rechnet die Höhe des Meers für ein Raster von Weltpunkten aus (Test b90-formel).
#include "meer_form.gdshaderinc"
uniform float solid = 0.0;
uniform vec2 area = vec2(40.0);

void fragment() {
	COLOR = vec4(surface_height((UV - 0.5) * area, solid), 0.0, 0.0, 1.0);
}
