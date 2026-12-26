shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
// Sailcloth and flags aboard the Marigold (voyage/ship.gd). UV runs across and
// down the cloth, UV2 is metres. Light comes through it from behind, and it
// makes way for the traveller like the timber (ship.gdshader).
uniform vec3 dye = vec3(.80, .74, .60);
uniform vec3 paint = vec3(.70, .42, .13);
uniform float mark = 0.;         // the flower on her main topsail
uniform float flutter = 0.;
uniform float peep = 0.;
uniform vec3 feet;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
global uniform vec4 sea_state;
varying vec3 focus;
varying float above_feet;

void vertex() {
	float loose = flutter * UV.x;
	VERTEX.x += sin(sea_state.x * 5.1 - UV.x * 7. + UV.y * 1.3) * loose * .22;
	VERTEX.y += sin(sea_state.x * 3.3 - UV.x * 5.) * loose * .10;
	// A sail breathes.
	VERTEX.z -= sin(sea_state.x * .9 + UV.y * 2.) * sin(UV.x * 3.1416) * sin(UV.y * 3.1416) * .09 * (1. - step(.001, flutter));
	focus = (VIEW_MATRIX * vec4(feet + vec3(0., 1., 0.), 1.)).xyz;
	above_feet = (MODEL_MATRIX * vec4(VERTEX, 1.)).y - feet.y;
}

void fragment() {
	float noise = fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(.06711, .00584))));
	if (peep > 0. && above_feet > .3 && VERTEX.z > focus.z + .3) {
		vec2 delta = VERTEX.xy * (focus.z / VERTEX.z) - focus.xy;
		if (smoothstep(peep * .7, peep, length(delta)) <= noise) discard;
	}
	float stain = texture(grain, UV2 * .06).r;
	float weave = texture(grain, UV2 * vec2(.9, .12)).r;
	vec3 cloth = dye * (.72 + .38 * stain) * (.90 + .18 * weave);
	// Seams between the cloths, a doubled hem, and rows of reef points.
	float seam = abs(fract(UV2.x / .62) - .5) * .62;
	float px = fwidth(UV2.x) * .7;
	cloth *= 1. - .30 * smoothstep(.025 + px, .010, .31 - seam) * step(flutter, .001);
	float edge = min(min(UV.x, 1. - UV.x), min(UV.y, 1. - UV.y));
	cloth *= mix(.80, 1., smoothstep(.0, .03, edge));
	if (flutter < .001) {
		float reef = step(abs(UV.y - .17), .004) + step(abs(UV.y - .30), .004);
		cloth *= 1. - .25 * min(reef, 1.);
	}
	if (mark > 0.) {
		vec2 q = (UV - vec2(.5, .52)) * vec2(mark, 1.) * 2.6;
		float r = length(q);
		float a = atan(q.y, q.x);
		float petals = .60 + .16 * abs(cos(a * 8.));
		float inner = .40 + .08 * abs(cos(a * 8. + 1.5708));
		float flower = smoothstep(petals + .02, petals - .02, r) * (1. - smoothstep(inner + .03, inner, r) * smoothstep(inner - .06, inner - .03, r));
		flower *= 1. - smoothstep(.20, .22, r) * smoothstep(.26, .24, r);
		cloth = mix(cloth, paint * (.75 + .4 * stain), flower * (.72 + .25 * smoothstep(.3, .6, weave)));
	}
	ALBEDO = cloth;
	ROUGHNESS = .95;
	SPECULAR = .08;
	BACKLIGHT = cloth * .55;
	TONE_PAINTED
}
