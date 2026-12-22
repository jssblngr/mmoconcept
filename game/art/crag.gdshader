shader_type spatial;
// Crags and sea stacks (world/pieces/crags.gd), in the same rock as the
// ground they stand on.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 facing;
#include "res://art/cliff.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float span = max(length(dFdx(world)), length(dFdy(world)));
	vec3 rock = cliff_face(grain, world, facing, span, .9).rgb;
	ALBEDO = rock * COLOR.rgb;
	ROUGHNESS = 1.;
	SPECULAR = .1;
}
