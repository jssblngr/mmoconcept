shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
#include "res://art/tone.gdshaderinc"
// A foot in a puddle (skies.gd splash): a ring that widens, and a few drops
// thrown up. COLOR: rg which way a drop goes, b how fast, a 1 for a drop and 0
// for the ring. INSTANCE_CUSTOM: x how large, y when, in seconds.
global uniform vec3 air_dim;
global uniform vec3 air_lamp;
uniform float clock = 0.;
varying float age;
varying float drop;

void vertex() {
	age = clock - INSTANCE_CUSTOM.y;
	drop = COLOR.a;
	float big = INSTANCE_CUSTOM.x;
	if (age < 0. || age > .75 || big <= 0.) {
		VERTEX = vec3(0.);
	} else if (drop > .5) {
		// Up and down again, and always turned to the eye.
		vec2 out_ = (COLOR.rg * 2. - 1.) * age * 1.5 * big;
		float high = age * (1.5 + 1.3 * COLOR.b) - 4.9 * age * age;
		vec3 at = vec3(out_.x, high, out_.y);
		vec3 right = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[0].xyz, 0.)).xyz;
		vec3 up = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[1].xyz, 0.)).xyz;
		vec2 corner = (UV * 2. - 1.) * step(0., high) * .030 * (.7 + COLOR.b);
		VERTEX = at + right * corner.x + up * corner.y * 1.7;
	} else {
		VERTEX = vec3(UV.x * 2. - 1., 0., UV.y * 2. - 1.) * big * (.25 + age * 1.5);
	}
}

void fragment() {
	vec2 q = UV * 2. - 1.;
	float r = length(q);
	vec3 light = air_dim * .8 + air_lamp * .3;
	light = mix(vec3(dot(light, vec3(.3, .6, .1))), light, .3) * vec3(1.02, 1., .95);
	ALBEDO = pow(max(light, vec3(0.)), vec3(2.2));
	float ring = smoothstep(.16, 0., abs(r - .84)) + .45 * smoothstep(.12, 0., abs(r - .52));
	ALPHA = mix(ring * .55 * (1. - smoothstep(.15, .75, age)), smoothstep(1., .55, r) * .8, step(.5, drop));
	TONE_LAID
}
