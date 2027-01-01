shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// The motes about a game master who comes or goes (passing.gd): two threads of them, the
// Sun's and the Moon's. Coming, they wind up out of the ground and in to the hands. Going,
// half are drawn down after them, and the rest stay in the air a while and go out. One
// quad for each, which faces the viewer: UV2.x is its number (moonglow.gd quads).
uniform vec3 stands;
uniform vec2 right = vec2(1., 0.);
uniform float clock = 0.;
uniform float going = 0.;
uniform float hole = 0.;
uniform float shut = 2.;             // s until the ground has closed
varying float bright;
varying vec3 colour;

void vertex() {
	float n = UV2.x;
	float own = fract(n * .618034);
	float other = fract(n * .754877 + .31);
	float hand = mod(n, 2.);         // 0 the Sun's, 1 the Moon's
	float start = atan(right.y, right.x) + hand * PI;
	float size = mix(.020, .052, other * other);
	vec3 at;
	if (going < .5) {
		float life = clamp((clock - .12 - own * .95) / (.85 + .35 * other), 0., 1.);
		float turn = start + life * 5.2 + (other - .5) * .5;
		float out_ = mix(.95, .30, pow(life, .8)) + (other - .5) * .12;
		at = vec3(cos(turn) * out_, mix(0., mix(.75, 1.9, other), life * life * .6 + life * .4), sin(turn) * out_);
		bright = smoothstep(0., .10, life) * (1. - smoothstep(.72, 1., life)) * step(.001, life) * step(life, .999);
	} else {
		float falls = step(mod(n, 4.), 1.5);
		float life = clamp((clock - .15 - own * .55) / .95, 0., 1.);
		float turn = start - life * 4.6 + (other - .5) * 1.2;
		vec3 down = vec3(cos(turn) * mix(.50, .12, life), mix(.5 + 1.3 * own, .02, life * life), sin(turn) * mix(.50, .12, life));
		// These let go as the coat goes by, and hang there.
		float long = clamp((clock - .35 - own * .5) / mix(2.0, 3.4, other), 0., 1.);
		float round_ = own * TAU * 3. + hand * PI + long * .8;
		float wide = .16 + .46 * other + long * .35;
		vec3 stay = vec3(cos(round_) * wide, (1. - own) * 1.55 + .15 + long * (.25 + .5 * other), sin(round_) * wide);
		at = mix(stay, down, falls);
		bright = mix(smoothstep(0., .08, long) * (1. - long) * (.75 + .25 * sin(clock * 7. + n * 4.)),
			smoothstep(0., .12, life) * (1. - smoothstep(.85, 1., life)), falls);
		size *= mix(1.15, 1., falls);
	}
	colour = hand < .5 ? mix(vec3(1., .50, .10), vec3(1., .84, .48), other) : mix(vec3(.20, .40, 1.), vec3(.68, .82, 1.), other);
	vec4 place = VIEW_MATRIX * vec4(stands + at, 1.);
	place.xy += (UV * 2. - 1.) * size * 2.2 * vec2(1., -1.);
	POSITION = PROJECTION_MATRIX * place;
}

void fragment() {
	float d = length(UV * 2. - 1.);
	float spark = smoothstep(.50, .12, d) + pow(max(0., 1. - d), 2.) * .55;
	ALBEDO = colour * spark * bright * 1.15;
	ALPHA = clamp(spark * .8, 0., 1.) * bright;
	TONE_MELTED
}
