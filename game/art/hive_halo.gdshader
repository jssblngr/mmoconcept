shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// The glow in the dusty air round whatever shines in the hive
// (world/pieces/hive.gd): one soft disc, turned to the eye.
uniform vec3 light = vec3(1., .7, .3);
uniform float strength = .15;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * size, 0.), vec4(INV_VIEW_MATRIX[1].xyz * size, 0.), vec4(INV_VIEW_MATRIX[2].xyz * size, 0.), MODEL_MATRIX[3]);
}

void fragment() {
	float d = clamp(1. - length(UV - .5) * 2., 0., 1.);
	ALBEDO = light * strength * d * d * (.55 + .45 * d);
	TONE_ADDED
}
