shader_type spatial;
#include "res://art/tone.gdshaderinc"
// The eggs in the pool on the hill (moonpool_view.gd): pale and cloudy, with a
// light far down in them that comes up. COLOR.r says which egg it is, COLOR.g
// how far up its own side.
#include "res://art/moonlight.gdshaderinc"
uniform float lit[7];
uniform float night = 1.;
varying flat int which;

void vertex() {
	which = int(COLOR.r * 7.);
}

void fragment() {
	float own = lit[clamp(which, 0, 6)];
	float facing = clamp(dot(NORMAL, VIEW), 0., 1.);
	float cloud = .5 + .5 * sin(UV.x * 19. + sin(UV.y * 13. + float(which) * 2.) * 1.6 + float(which) * 3.);
	ALBEDO = mix(vec3(.60, .66, .74), vec3(.78, .80, .84), cloud);
	ROUGHNESS = .35;
	// Asleep they hold a little of it, enough to be found by.
	vec3 asleep = vec3(.16, .34, .42) * (.35 + .35 * facing) * mix(.5, 1., cloud);
	float breath = 1. + .06 * sin(TIME * .9 + float(which) * 1.7);
	vec3 awake = mix(MOON_BLUE * 1.1 + .06, vec3(.86, .92, 1.), pow(facing, 1.4)) * mix(.85, 1.15, cloud) * 1.25 * breath;
	EMISSION = mix(asleep * mix(.35, 1., night), awake, own * night);
	TONE_PAINTED
	TONE_SHONE
}
