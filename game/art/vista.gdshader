shader_type spatial;
render_mode cull_disabled;
// A streamed tile owns its entire footprint, even on a steep slope. The
// paint is clear (alpha 0) where there is water.
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D coverage : filter_nearest, repeat_disable;
uniform bool seam = false;
// world/biome.png: woods, needles, marsh and heath, as the ground near by has them.
uniform sampler2D biome : filter_linear, repeat_disable, hint_default_transparent;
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
	// Turf takes the shade of its country: crowns and floor of a wood together.
	vec2 span = vec2(textureSize(biome, 0)) * 8.;
	vec4 country = texture(biome, vec2(world.x, span.y + world.z) / span);
	float turf = smoothstep(.80, .97, land.g / max(land.r, .001)) * smoothstep(.30, .18, land.b / max(land.g, .001));
	vec3 shade = vec3(1.) + country.x * vec3(-.22, -.36, -.08) + country.y * vec3(-.50, -.46, -.05)
			+ country.z * vec3(-.30, -.44, .0) + country.w * vec3(.14, -.26, 1.3);
	color *= mix(vec3(1.), max(shade, vec3(.3)), turf);
	land.rgb = color;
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
