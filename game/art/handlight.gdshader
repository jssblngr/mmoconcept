shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// The light at a game master's hand (handlight.gd), and what falls from it: motes that
// stay where the hand was and go up and out, so that somebody who walks leaves them
// behind. Faces the viewer. One quad for the light and one for each mote: UV2.x is 0 or
// the mote's number (moonglow.gd quads).
const int PAST = 9;
uniform vec3 path[PAST];      // where the hand is, and where it was: world places, newest first
uniform float since = 0.;     // seconds from the second of them to now
uniform float every = .2;     // and between the rest
uniform float clock = 0.;
uniform vec3 deep = vec3(1., .5, .1);
uniform vec3 pale = vec3(1., .8, .4);
uniform float wide = .3;
uniform float shows = 1.;      // less while the hand is not clear of the ground (passing.gd)
varying float bright;
varying float speck;

void vertex() {
	float long = since + every * float(PAST - 2);
	vec3 centre = path[0];
	float size = wide * (.94 + .06 * sin(clock * 1.7));
	bright = 1.;
	speck = step(.5, UV2.x);
	if (speck > .5) {
		float own = fract(UV2.x * .618034);
		float t = clock * mix(.62, .86, own) + own * 7.;
		float life = fract(t);
		float turn = floor(t);
		// How long ago it left, and where the hand was then.
		float age = life / mix(.62, .86, own);
		float k = age < since ? age / max(since, .001) : 1. + (age - since) / every;
		int i = clamp(int(k), 0, PAST - 2);
		centre = mix(path[i], path[i + 1], clamp(k - float(i), 0., 1.));
		float a = turn * 2.4 + UV2.x * 2.399 + life * mix(1.2, 2.6, own);
		float out_ = mix(.03, .17, fract(own * 5.7 + turn * .37)) * (.5 + life);
		centre += vec3(cos(a) * out_, life * life * mix(.30, .75, own) - .03, sin(a) * out_);
		size = mix(.018, .040, fract(own * 3.1 + turn * .61)) * (1. - life * .5);
		bright = smoothstep(0., .12, life) * (1. - life) * (.75 + .25 * sin(clock * 9. + UV2.x * 4.));
	}
	vec4 at = VIEW_MATRIX * vec4(centre, 1.);
	at.xy += (UV * 2. - 1.) * size * vec2(1., -1.);
	at.z += .05;
	POSITION = PROJECTION_MATRIX * at;
}

void fragment() {
	float d = length(UV * 2. - 1.);
	float soft = max(0., 1. - d);
	float core = pow(soft, 2.3);
	vec3 air = mix(deep, pale, soft * .8) * core * 1.05;
	float spark = smoothstep(1., .25, d) * bright;
	ALBEDO = mix(air, mix(deep, pale, .8) * spark * 1.1, speck);
	ALBEDO *= shows;
	// By day light on light would not be seen: a little of what is behind it goes.
	ALPHA = mix(core * .40, spark * .75, speck) * shows;
	TONE_MELTED
}
