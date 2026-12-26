// The trunk of an ash where it stands between the camera and somebody at work
// (making/felling_view.gd).
shader_type spatial;
render_mode cull_disabled, depth_draw_always, shadows_disabled;
#include "res://art/tone.gdshaderinc"
instance uniform float thin = 0.0;

void fragment() {
	ALBEDO = COLOR.rgb * .8;
	ROUGHNESS = 1.;
	SPECULAR = .1;
	ALPHA = 1. - .75 * thin;
	TONE_LAID_LIT
}
