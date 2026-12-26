shader_type spatial;
// art/leaves.gdshader for an ash that is felled (making/felling_view.gd): the
// sprays thin out one by one when they hang between you and whoever you follow.
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
// How many are gone, 0 to 1. ALPHA of the colour is each spray's own place in line.
instance uniform float ghost = 0.0;
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float high = max(VERTEX.y, 0.) * .02;
	VERTEX.x += high * sin(TIME * 1.1 + root.x * .3 + VERTEX.z * 1.7 + VERTEX.y);
	VERTEX.z += high * cos(TIME * .9 + root.z * .3 + VERTEX.x * 1.7);
}

void fragment() {
	if (COLOR.a < ghost) discard;
	vec4 ink = texture(atlas, UV, .2);
	// Keep the painted light and shade within each spray, not its hue.
	float shade = dot(ink.rgb, vec3(.34, .5, .16)) * 3.4;
	ALBEDO = COLOR.rgb * mix(.55, 1.45, clamp(shade, 0., 1.));
	ALPHA = ink.a;
	ALPHA_SCISSOR_THRESHOLD = .38;
	ROUGHNESS = 1.;
	SPECULAR = .1;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	TONE_PAINTED
}
