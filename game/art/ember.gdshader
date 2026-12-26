shader_type spatial;
#include "res://art/tone.gdshaderinc"
// A coal, and what it turns into (ember.gd). heat 0 is black and cold, .5 has
// a red thread in every crack, 1 is gold with a white heart and a dark crust
// here and there. It breathes a little and never flickers: a flame does that.
uniform float heat = 1.0;
// Lit, but burning low: a small amber, with more of the crust dark (training.gd bright).
uniform float low = 0.0;
// A Healer giving their own Health (0.68): deep red, from the heart out, and
// brighter for a moment with each beat of it.
uniform float own = 0.0;
uniform float pulse = 0.0;

float dice(vec3 p) {
	p = fract(p * .3183 + .1);
	p *= 17.;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float cloudy(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3. - 2. * f);
	return mix(mix(mix(dice(i), dice(i + vec3(1, 0, 0)), f.x), mix(dice(i + vec3(0, 1, 0)), dice(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(dice(i + vec3(0, 0, 1)), dice(i + vec3(1, 0, 1)), f.x), mix(dice(i + vec3(0, 1, 1)), dice(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	vec3 at = vec3(UV, UV2.x);
	float vein = abs(cloudy(at * 2.3 + 5.) - .5) * 2.;       // 0 along a crack
	float crust = cloudy(at * 3.1 + 11.);
	float crack = 1. - smoothstep(.0, .10 + .55 * heat, vein);
	float awake = smoothstep(.0, .15, heat);
	float gold = smoothstep(.55, 1., heat);
	float breath = 1. + .05 * sin(TIME * 1.3);
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0., 1.);
	vec3 red = vec3(1., .13, .02);
	vec3 white = vec3(1., .86, .55);
	vec3 fire = mix(red, mix(vec3(1., .55, .12), white, .35 + .65 * facing), gold);
	float shown = mix(crack * awake * .9, mix(1., .42, smoothstep(.55, .85, crust)), gold);
	float dim = smoothstep(.0, .5, low);
	fire = mix(fire, mix(vec3(1., .40, .05), vec3(1., .58, .16), facing), dim);
	shown *= mix(1., .62, dim) * mix(1., .8, low);
	ALBEDO = mix(vec3(.022, .021, .024), vec3(.10, .05, .02), gold);
	ROUGHNESS = mix(.38, .9, heat);
	SPECULAR = .6;
	vec3 blood = mix(vec3(.55, .008, .012), vec3(1., .06, .03), .25 + .75 * facing);
	EMISSION = mix(fire * shown * mix(1.1, 1.75, gold), blood * mix(.75, 1., shown) * (.9 + 1.1 * pulse), own) * breath;
	TONE_PAINTED
	TONE_SHONE
}
