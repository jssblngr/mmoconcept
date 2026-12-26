shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// Moonlight on the ground about somebody (moonglow.gd): ripples of light over
// everything near them, and a ring that spreads from each step, as on water.
// A box round them is drawn from the inside. For each point of it the depth
// picture says where in the world it is that one sees there.
#include "res://art/moonlight.gdshaderinc"
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform float reach = 6.;
uniform float strength = 0.;
uniform vec3 stands;
uniform vec4 steps[8]; // east, south, seconds since, how hard
uniform vec4 crest = vec4(0., 0., 1., 9.); // the wide one: east, south, how far gone (1 is over), how wide

void fragment() {
	float depth = texture(depth_map, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, depth) * 2. - 1.;
#else
	vec3 ndc = vec3(SCREEN_UV * 2. - 1., depth);
#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.);
	vec3 seen = (INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.)).xyz;
	vec3 off = seen - stands;
	float far = length(off.xz) / reach;
	float fall = max(0., 1. - far);
	fall *= fall * smoothstep(4., 1., abs(off.y));
	vec3 lit = vec3(0.);
	if (fall > .0) {
		// Only blue is added here: whatever grows there is green enough.
		vec3 blue = vec3(.22, .36, 1.);
		float net = moon_net(seen.xz * 1.55 + off.y * .5, TIME * .9);
		lit = blue * (net * net * .20 + net * .09) * fall + MOON_BLUE * fall * fall * .05;
		for (int i = 0; i < 8; i++) {
			if (steps[i].w <= 0.) continue;
			float age = steps[i].z;
			float from = distance(seen.xz, steps[i].xy) - .10 - age * .62;
			float left = max(0., 1. - age / 2.4);
			float ring = exp(-from * from * 150. / (1. + age * 1.5)) + .35 * exp(-(from + .24) * (from + .24) * 220.) * step(.4, age);
			lit += mix(blue, MOON_PALE, left) * ring * left * steps[i].w * .62 * smoothstep(1.2, .3, abs(off.y));
		}
	}
	if (crest.z < 1.) {
		// Fast at first, and slower as it widens.
		float edge = crest.w * (1. - pow(1. - crest.z, 1.7));
		float from = distance(seen.xz, crest.xy) - edge;
		float ring = exp(-from * from * 14.) + .4 * exp(-(from + .8) * (from + .8) * 9.) * step(.1, crest.z);
		lit += mix(vec3(.22, .36, 1.), MOON_PALE, .5 - .5 * crest.z) * ring * .5 * sqrt(1. - crest.z) * smoothstep(3., 1., abs(off.y));
	}
	// Faded in the colour, as in healing.gdshader.
	ALBEDO = lit * strength;
	ALPHA = 1.;
	TONE_ADDED
}
