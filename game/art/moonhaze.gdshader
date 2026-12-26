shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// The air about somebody who has some moonlight on them (moonglow.gd), and a few
// specks of it that drift up out of the ground and go out. Faces the viewer.
// One quad for the air and one for each speck: UV2.x is 0 or the speck's number.
#include "res://art/moonlight.gdshaderinc"
uniform float strength = 0.;
uniform float tall = 1.75;
varying float bright;
varying float speck;

void vertex() {
	vec3 centre = vec3(0., tall * .52, 0.);
	float size = tall * .95;
	bright = 1.;
	speck = step(.5, UV2.x);
	if (speck > .5) {
		float own = fract(UV2.x * .618034);
		float t = TIME * mix(.07, .12, own) + own * 7.;
		float life = fract(t);
		float a = (floor(t) * 2.4 + UV2.x * 2.399) + life * .9;
		float out_ = mix(.35, 1.15, fract(own * 5.7 + floor(t) * .37));
		centre = vec3(cos(a) * out_, life * tall * mix(.7, 1.25, own), sin(a) * out_);
		size = mix(.014, .028, own);
		bright = sin(life * PI) * (.6 + .4 * sin(TIME * 2.1 + UV2.x * 4.));
	}
	vec4 at = VIEW_MATRIX * vec4((MODEL_MATRIX * vec4(0., 0., 0., 1.)).xyz + centre, 1.);
	at.xy += (UV * 2. - 1.) * size * vec2(1., -1.);
	POSITION = PROJECTION_MATRIX * at;
}

void fragment() {
	float d = length(UV * 2. - 1.);
	float soft = max(0., 1. - d);
	vec3 air = mix(MOON_BLUE, MOON_PALE, soft * .55) * soft * soft * .30;
	vec3 spark = MOON_PALE * smoothstep(1., .2, d) * 1.1;
	ALBEDO = mix(air, spark, speck) * bright * strength;
	ALPHA = 1.;
	TONE_ADDED
}
