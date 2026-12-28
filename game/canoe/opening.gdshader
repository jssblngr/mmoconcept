shader_type spatial;
render_mode unshaded, depth_draw_always, cull_disabled, shadows_disabled;
#include "res://art/tone.gdshaderinc"
// Lies over the opening of a canoe and is not seen. It only says that something is
// there, before the water is drawn (world/ground.gd surface), so that the lake does not
// show inside the boat.
void fragment() {
	ALBEDO = vec3(0.);
	ALPHA = 0.;
	TONE_LAID
}
