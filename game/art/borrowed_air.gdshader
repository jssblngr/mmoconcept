shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// The air about somebody who has borrowed something (borrowed.gd), and the sparks that go
// up out of it. Faces the viewer. One quad for the air and one for each spark: UV2.x is 0
// or the spark's number (moonglow.gd quads).
uniform float strength = 0.;
uniform float moon = 0.;
uniform float burst = 0.;
uniform float tall = 1.75;
uniform float feet = 0.;      // how high this is above their feet, for what is at a hand
#include "res://art/healing.gdshaderinc"
varying float bright;
varying float speck;
varying float above;

void vertex() {
	vec3 centre = vec3(0., tall * .55, 0.);
	float size = tall * mix(.80, .72, moon) * (1. + burst * .35);
	bright = 1.;
	speck = step(.5, UV2.x);
	if (speck > .5) {
		float own = fract(UV2.x * .618034);
		float t = TIME * mix(mix(.75, 1.15, own), mix(.16, .24, own), moon) + own * 7.;
		float life = fract(t);
		float a = floor(t) * 2.4 + UV2.x * 2.399 + life * mix(.5, 1.6, moon);
		float out_ = mix(.22, .52, fract(own * 5.7 + floor(t) * .37)) * mix(1. - life * .35, 1., moon) * min(1., tall / 1.4);
		centre = vec3(cos(a) * out_, tall * (.12 + life * mix(.85, 1.25, own)), sin(a) * out_);
		size = mix(mix(.020, .042, own), mix(.022, .038, own), moon) * mix(1. - life * .6, 1., moon);
		bright = sin(life * PI) * (.75 + .25 * sin(TIME * 9. + UV2.x * 4.));
	}
	vec4 at = VIEW_MATRIX * vec4((MODEL_MATRIX * vec4(0., 0., 0., 1.)).xyz + centre, 1.);
	at.xy += (UV * 2. - 1.) * size * vec2(1., -1.);
	above = feet + centre.y + (1. - UV.y * 2.) * size;
	POSITION = PROJECTION_MATRIX * at;
}

void fragment() {
	float d = length(UV * 2. - 1.);
	float soft = max(0., 1. - d);
	vec3 deep = mix(vec3(.95, .30, .05), vec3(.02, .62, .48), moon);
	vec3 pale = mix(vec3(1., .74, .34), vec3(.55, 1., .86), moon);
	float breath = mix(.86 + .14 * sin(TIME * 11.) * sin(TIME * 7.3), .8 + .2 * sin(TIME * 2.2), moon);
	vec3 air = mix(deep, pale, soft * soft * .5) * soft * soft * (.42 + burst * .7) * breath * in_the_dark(.30);
	air *= smoothstep(-.1, .5, above);
	vec3 spark = pale * smoothstep(1., .2, d) * 1.2 * in_the_dark(.7);
	ALBEDO = mix(air, spark, speck) * bright * strength;
	ALPHA = 1.;
	TONE_ADDED
}
