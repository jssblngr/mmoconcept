shader_type spatial;
render_mode cull_disabled;
// A streamed tile owns its entire footprint, even on a steep slope. The
// paint is clear (alpha 0) where there is water.
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D coverage : filter_nearest, repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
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
		vec2 field = world.xz * vec2(1., -1.);
		vec2 dx = dFdx(field);
		vec2 dy = dFdy(field);
		vec3 from = normalize(world - CAMERA_POSITION_WORLD);
		float slant = sea_slant(from);
		vec3 sea = deep_sea(sea_ripple(grain, field, dx, dy)) * .96;
		// Surf along a coast too far away to have its tiles.
		vec4 here = water_at(world.xz);
		float to_shore = here.z + FLOOD * sea_state.y * tidal(here.w);
		float foam = surf_foam(to_shore, world.xz, here.w) * .7 * smoothstep(1400., 500., distance(world, CAMERA_POSITION_WORLD));
		sea = mix(sea, vec3(.62, .70, .68), foam);
		slant *= 1. - foam;
		color = mix(land.rgb, sea * (1. - slant), wet);
		EMISSION = (air_haze * slant * .8 + sea_road(grain, field, dx, dy, from) * (1. - foam)) * wet;
	}
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = .1;
}
