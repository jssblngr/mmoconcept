shader_type spatial;
#include "res://art/tone.gdshaderinc"
// What lies outside the region (vista.gd): hills by their own colour, and
// sea where the vertex alpha is 0.
varying vec3 world;
#include "res://art/sea.gdshaderinc"
#include "res://art/weather.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 color = COLOR.rgb;
	float lying = snow_lying(world);
	if (lying > .05) color = mix(color, snow_color(.78), snow_cover(lying, cloud_noise(world.xz * .021), 1.) * .85);
	color *= cloud_light(world.xz);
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
	TONE_PAINTED
	TONE_SHONE
}
