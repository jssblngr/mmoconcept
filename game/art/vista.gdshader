shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
// A streamed tile owns its entire footprint, even on a steep slope. The
// paint is clear (alpha 0) where there is water.
uniform sampler2D paint : filter_linear_mipmap, repeat_disable;
uniform sampler2D coverage : filter_nearest, repeat_disable;
uniform bool seam = false;
// world/biome.png: woods, needles, marsh and heath, as the ground near by has them.
uniform sampler2D biome : filter_linear, repeat_disable, hint_default_transparent;
varying vec3 world;
#include "res://art/water.gdshaderinc"
#include "res://art/weather.gdshaderinc"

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
	// As deep as the grass near by (0.62), in the same broad patches: from the
	// lighthouse the two lie side by side.
	float broad = cloud_noise(world.xz * .021) * .6 + cloud_noise(world.xz * .0067 + 31.) * .4;
	color *= mix(vec3(1.), mix(vec3(.50, .53, .40), vec3(.70, .70, .55), smoothstep(.3, .7, broad)), turf);
	color = mix(color, vec3(dot(color, vec3(.40, .52, .08))) * vec3(1.30, 1.06, .62), turf * year_state.z * .55 * (1. - country.y));
	// Broad woods turn together in the distance, then stand grey and bare until
	// their leaves open in spring.
	float bare = year_state.x > 0. ? year_state.y : smoothstep(.12, .48, year_state.y);
	color = mix(color, dot(color, vec3(.35, .55, .10)) * mix(vec3(2.0, 1.15, .32), vec3(1.25, 1.06, .92), bare), country.x * turf * max(year_state.x * (1. - bare), bare) * .72);
	float cast = cloud_light(world.xz);
	float lying = snow_lying(world + vec3(0., 1., 0.));
	if (lying > .05) {
		float rough = cloud_noise(world.xz * .045) * .6 + cloud_noise(world.xz * .17 + 9.) * .4;
		// Under trees the white is broken by their dark.
		float woods = clamp(country.x * .45 + country.y * .85, 0., 1.);
		color = mix(color, snow_color(.80), snow_cover(lying, rough, 1.) * mix(1., .34 + .4 * rough, woods));
	}
	color *= cast;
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
		if (ice_high.w > .5 && here.w < .05 && length(here.xy) < .2) {
			float c = coldness(world.z, world.y + 1.);
			float drift = by_cold(drift_low, drift_high, c);
			float rough = cloud_noise(p * .06);
			vec3 floor_ = mix(mix(vec3(.34, .45, .52), vec3(.52, .61, .67), rough), snow_color(.8), snow_cover(drift, rough, 1.));
			sea = mix(sea, floor_ * daylit(vec3(0., 1., 0.)), ice_over(by_cold(ice_low, ice_high, c), here.z, rough));
		}
		sea *= mix(1., cast, .6);
		color = land.rgb * (1. - wet);
		EMISSION = sea * wet;
	}
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = .1;
	TONE_PAINTED
	TONE_SHONE
}
