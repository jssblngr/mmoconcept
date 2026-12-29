shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords;
#include "res://art/tone.gdshaderinc"
// A fire (0.44): tongues of flame, embers, a little smoke and the glow round
// it, all in one draw. Built by world/pieces/flame.gd. Every quad turns to
// the camera; CUSTOM0 says what it is:
//   x  0 flame, 1 ember, 2 smoke, 3 glow, 4 chimney smoke     y  its own seed, 0 to 1
//   z  width in metres                        w  height, or how far it climbs
global uniform vec3 air_haze;
#include "res://art/mist.gdshaderinc"
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
// 0 by day, 1 at night (lamps.gd). The glow only shows against the dark.
uniform float dark = .6;
// How well it burns: a torch is lit at dusk and dies down at dawn.
instance uniform float burn : hint_range(0., 1.) = 1.;
// How far a torch in the hand has burned down (torch.gd). Every other fire says nothing.
instance uniform float low : hint_range(0., 1.) = 0.;
// How far it is the Sun's own fire (sunfire.gd): pale and tall, and it shows by day.
instance uniform float gold : hint_range(0., 1.) = 0.;
varying flat vec2 what;
varying float age;

void vertex() {
	float kind = CUSTOM0.x;
	float seed = CUSTOM0.y;
	float grow = length(MODEL_MATRIX[1].xyz);
	vec2 size = CUSTOM0.zw * grow;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 lens = INV_VIEW_MATRIX[1].xyz;
	vec2 corner = vec2(UV.x - .5, 1. - UV.y);
	vec3 at = VERTEX;
	age = 0.;
	// The same slow breeze as the meadow's.
	float gust = sin(TIME * .9 + at.x * .06 + at.z * .05) * .5 + .5;
	vec3 wind = vec3(.55, 0., .22) * (.35 + .65 * gust);
	if (kind < .5) {
		// Leaning back a little, or the high camera would squash it.
		vec3 up = normalize(mix(vec3(0., 1., 0.), lens, .38));
		float beat = 1. + .10 * sin(TIME * (7. + 4. * seed) + seed * 40.) + .06 * sin(TIME * 17.3 + seed * 90.);
		float tall = size.y * beat * (.25 + .75 * burn);
		tall *= (1. - .44 * low) * (1. + .30 * gold);
		at += right * corner.x * size.x * (.5 + .5 * burn) * (1. - .30 * low) + up * corner.y * tall;
		at += wind * corner.y * corner.y * size.y * .30;
	} else if (kind < 1.5) {
		age = fract(TIME * mix(.45, .85, fract(seed * 7.3)) + seed);
		float run = floor(TIME * mix(.45, .85, fract(seed * 7.3)) + seed);
		vec2 stray = vec2(fract(sin(run * 12.9 + seed * 78.2) * 437.5), fract(sin(run * 39.3 + seed * 11.1) * 731.7)) - .5;
		at.y += age * size.y;
		at.xz += stray * grow * (.25 + age * .7) + wind.xz * age * age * size.y * .55;
		at.x += sin(TIME * 5. + seed * 30.) * .05 * age * grow;
		float speck = size.x * (1. + .7 * gold) * (1. - age * .6) * step(.02, burn);
		at += (right * corner.x + lens * (corner.y - .5)) * speck;
	} else if (kind < 2.5 || kind > 3.5) {
		age = fract(TIME * (kind > 3. ? .085 + .12 * low : .16) + seed);
		at.y += age * size.y;
		at += wind * age * age * size.y * .5;
		float puff = size.x * (.45 + (kind > 3. ? 2.4 : 1.5) * age) * (kind > 3. ? 1. - .72 * low : 1.);
		at += (right * corner.x + lens * (corner.y - .5)) * puff;
	} else {
		float beat = 1. + .05 * sin(TIME * 8.3 + seed * 9.) + .03 * sin(TIME * 13.1);
		at += (right * corner.x + lens * (corner.y - .5)) * size.x * beat;
	}
	VERTEX = at;
	what = vec2(kind, seed);
}

vec3 ink(vec3 c) {
	return pow(c, vec3(2.2));
}

void fragment() {
	float kind = what.x;
	float seed = what.y;
	vec2 p = vec2(UV.x * 2. - 1., 1. - UV.y);
	vec3 color = vec3(0.);
	float cover = 0.;
	if (kind < .5) {
		float t = TIME * (.85 + .3 * seed);
		float slow = texture(grain, vec2(p.x * .05 + seed * 3.7, p.y * .06 - t * .12)).r - .5;
		float quick = texture(grain, vec2(p.x * .07 + seed * 1.9, p.y * .075 - t * .27)).r - .5;
		// Licks sideways more the higher it climbs.
		float x = p.x + slow * p.y * 2.6 + quick * p.y * .9;
		float wide = pow(max(1. - p.y, 0.), .75) * smoothstep(-.10, .22, p.y) * .86;
		float inside = 1. - abs(x) / max(wide, .001);
		float heat = min(inside, 1.) * .95 - p.y * .52 + quick * 1.25 * (.2 + p.y) + slow * .5 - .13 * low;
		// Painted bands rather than a photograph's blur.
		vec3 red = ink(vec3(.80, .20, .05));
		vec3 orange = ink(vec3(1., .47, .09));
		vec3 amber = ink(vec3(1., .76, .24));
		vec3 pale = ink(vec3(1., .95, .68));
		red = mix(red, ink(vec3(1., .62, .12)), gold);
		orange = mix(orange, ink(vec3(1., .80, .26)), gold);
		amber = mix(amber, ink(vec3(1., .92, .56)), gold);
		pale = mix(pale, ink(vec3(1., 1., .93)), gold);
		color = mix(red, orange, smoothstep(.12, .20, heat));
		color = mix(color, amber, smoothstep(.34, .44, heat));
		color = mix(color, pale, smoothstep(.60, .74, heat));
		cover = smoothstep(.02, .10, heat) * smoothstep(0., .12, burn);
		color *= cover;
		// The cool rim only adds its light, so tongues melt into each other.
		cover *= .85 * smoothstep(.10, .46, heat);
	} else if (kind < 1.5) {
		float spot = 1. - smoothstep(.35, 1., length(p * vec2(1., 2.) - vec2(0., 1.)));
		color = mix(ink(vec3(1., .78, .35)), ink(vec3(.95, .30, .06)), age) * spot * (1. - age * age) * burn;
	} else if (kind < 2.5 || kind > 3.5) {
		vec2 q = p * vec2(1., 2.) - vec2(0., 1.);
		float curl = texture(grain, UV * .10 + vec2(seed * 5.1, seed - TIME * .012)).r;
		float body = smoothstep(1., .15, length(q) + (curl - .5) * 1.5);
		cover = body * (kind > 3. ? .30 : .20) * smoothstep(0., .18, age) * (1. - smoothstep(.45, 1., age)) * burn;
		cover *= 1. + (kind < 3. ? 2.2 : 1.1) * low;
		// Lit from below while it is near the flames.
		vec3 grey = mix(vec3(.30, .29, .28), vec3(.055, .06, .08), dark);
		if (kind > 3.) grey = mix(vec3(.52, .52, .52), vec3(.085, .10, .16), dark);
		// Steam, off hot water (world/pieces/refuge.gd): white, and grey at night.
		if (kind > 3.) grey = mix(grey, mix(vec3(.80, .83, .84), vec3(.23, .26, .33), dark), gold);
		// A torch going out has nobody else to show its smoke.
		grey = mix(grey, vec3(.30, .29, .29), low * .8);
		vec3 lit = kind > 3. ? grey : grey + ink(vec3(.75, .36, .14)) * dark * .6;
		color = mix(lit, grey, smoothstep(0., .45, age)) * cover;
	} else {
		float far = length(p * vec2(1., 2.) - vec2(0., 1.));
		float halo = pow(max(1. - far, 0.), 2.2);
		color = ink(mix(mix(vec3(1., .52, .18), vec3(1., .36, .10), low), vec3(1., .80, .38), gold)) * (1. - .55 * low) * halo * (.10 + .55 * dark + .22 * gold) * burn * (.92 + .08 * sin(TIME * 9.7 + seed * 5.));
	}
	ALBEDO = color;
	ALPHA = cover;
	FOG = misted(VERTEX, cover);
	TONE_MELTED
}
