shader_type spatial;
#include "res://art/tone.gdshaderinc"
// Crags and sea stacks (world/pieces/crags.gd), in the same rock as the
// ground they stand on.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 facing;
#include "res://art/cliff.gdshaderinc"
#include "res://art/weather.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float span = max(length(dFdx(world)), length(dFdy(world)));
	vec3 rock = cliff_face(grain, world, facing, span, .9).rgb;
	rock *= COLOR.rgb;
	float lying = snow_lying(world);
	if (lying > .05) rock = mix(rock, snow_color(.75), snow_cover(lying, texture(grain, world.xz * .31).r, facing.y));
	ALBEDO = rock * cloud_light(world.xz);
	ROUGHNESS = 1.;
	SPECULAR = .1;
	TONE_PAINTED
}
