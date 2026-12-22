shader_type spatial;
// What lies outside the region (vista.gd): hills by their own colour, and
// sea where the vertex alpha is 0.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;
#include "res://art/sea.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 color = COLOR.rgb;
	float wet = 1. - smoothstep(.0, .5, COLOR.a);
	if (wet > .01) {
		vec2 field = world.xz * vec2(1., -1.);
		vec2 dx = dFdx(field);
		vec2 dy = dFdy(field);
		vec3 from = normalize(world - CAMERA_POSITION_WORLD);
		float slant = sea_slant(from);
		color = mix(color, deep_sea(sea_ripple(grain, field, dx, dy)) * .96 * (1. - slant), wet);
		EMISSION = (air_haze * slant * .8 + sea_road(grain, field, dx, dy, from)) * wet;
	}
	ALBEDO = color;
	ROUGHNESS = 1.;
	SPECULAR = .1;
}
