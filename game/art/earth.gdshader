shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
// Bare earth laid over the forest floor (world/pieces/remains.gd). COLOR's alpha is
// how much of it there is: it breaks up into crumbs toward its edge.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	float fine = texture(grain, world.xz * .83).r;
	float broad = texture(grain, world.xz * .19 + .3).r;
	float crumbs = texture(grain, world.xz * 2.1 + .7).r;
	if (COLOR.a < .30 + (fine - .5) * .9 + (crumbs - .5) * .5) discard;
	ALBEDO = COLOR.rgb * (.62 + .5 * fine + .35 * broad) * mix(.78, 1.12, smoothstep(.40, .60, crumbs));
	ROUGHNESS = .95;
	SPECULAR = .15;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	TONE_PAINTED
}
