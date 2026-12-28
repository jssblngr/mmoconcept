shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
// White threads: on bark, over needles, and hung from trunk to trunk
// (world/pieces/threads.gd). Cut out, not seen through, so that a wood full of
// them costs little and nothing has to be drawn in order.
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform float sways = 0.;
uniform float thin = .34;
varying vec3 world;
varying float lying;
#include "res://art/weather.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	// COLOR.r: how loosely it hangs here.
	float t = TIME * .55 + world.x * .21 + world.z * .17;
	vec3 push = vec3(sin(t), 0., sin(t * .83 + 1.7)) * COLOR.r * sways;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(push, 0.)).xyz;
	lying = snow_lying(world);
}

void fragment() {
	vec4 tap = texture(sheet, UV);
	vec2 px = UV * vec2(2048., 512.);
	float level = max(0., .5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	float there = tap.a * (1. + level * .45) * COLOR.g;
	vec3 white = vec3(.60, .62, .61) * mix(.62, 1.05, tap.r);
	ALBEDO = white * mix(1., cloud_light(world.xz), .8);
	ALPHA = there;
	ALPHA_SCISSOR_THRESHOLD = thin;
	ROUGHNESS = .8;
	SPECULAR = .3;
	BACKLIGHT = white * .35;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	TONE_PAINTED
}
