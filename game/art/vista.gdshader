shader_type spatial;
render_mode cull_disabled;
// A streamed tile owns its entire footprint, even on a steep slope. The
// paint is clear (alpha 0) where there is water.
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D coverage : filter_nearest, repeat_disable;
uniform bool seam = false;
varying vec3 world;
#include "res://art/water.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (!seam && texture(coverage, UV).r > 0.5) {
		discard;
	}
	vec4 land = texture(paint, UV);
	vec3 color = land.rgb;
	float wet = 1. - smoothstep(.35, .65, land.a);
	if (wet > .01) {
		vec2 p = world.xz;
		float span = max(length(dFdx(p)), length(dFdy(p)));
		vec3 from = normalize(world - CAMERA_POSITION_WORLD);
		vec4 here = water_at(p);
		vec3 sea = deep_sea(p, from, span, mix(.35, 1., smoothstep(0., .5, here.w)) * sea_state.z);
		// Surf along a coast too far away to have its tiles.
		float to_shore = here.z + FLOOD * sea_state.y * tidal(here.w);
		float white = surf_foam(to_shore, p, here.w) * .7 * smoothstep(1400., 500., distance(world, CAMERA_POSITION_WORLD));
		sea = mix(sea, vec3(.66, .74, .73) * daylit(vec3(0., 1., 0.)), white);
		color = land.rgb * (1. - wet);
		EMISSION = sea * wet;
	}
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = .1;
}
