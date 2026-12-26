shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://art/tone.gdshaderinc"
// The ring at the feet of whoever mends or is mended (traveler.gd).
#include "res://art/healing.gdshaderinc"
uniform vec3 tint = vec3(1.0, 0.82, 0.48);

void fragment() {
	ALBEDO = tint * in_the_dark(0.34);
	TONE_PAINTED
}
