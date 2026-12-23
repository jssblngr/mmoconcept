shader_type spatial;
// What lies outside the region (vista.gd): hills by their own colour, and
// sea where the vertex alpha is 0.
varying vec3 world;
#include "res://art/sea.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 color = COLOR.rgb;
	float wet = 1. - smoothstep(.0, .5, COLOR.a);
	if (wet > .01) {
		vec2 p = world.xz;
		float span = max(length(dFdx(p)), length(dFdy(p)));
		vec3 from = normalize(world - CAMERA_POSITION_WORLD);
		color *= 1. - wet;
		EMISSION = deep_sea(p, from, span, sea_state.z) * wet;
	}
	ALBEDO = color;
	ROUGHNESS = 1.;
	SPECULAR = .1;
}
