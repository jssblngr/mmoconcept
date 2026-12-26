shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
#include "res://art/tone.gdshaderinc"
// The way back (wisp_view.gd): fine strands of moonlight that wind round each
// other in the air from the light towards the body, and motes that drift along
// them, always homeward. Nothing on the ground, and no light of its own on it.
// UV.x is how far along, UV.y across, UV2.x which strand (or mote, from 8 on).
uniform vec3 from;
uniform vec3 to;
uniform float high[13];      // the ground's height along the way
uniform float shown = 0.;
uniform float reaches = 1.;  // 1 when it ends at the body, 0 when it is lost in the mist
varying float along;
varying float across;
varying float mote;
varying float seed;
varying float sheet;

float ground(float t) {
	float f = clamp(t, 0., 1.) * 12.;
	int i = int(min(floor(f), 11.));
	float k = f - float(i);
	return mix(high[i], high[i + 1], k * k * (3. - 2. * k));
}

vec3 way(float t, float strand) {
	vec3 line = to - from;
	float far = max(length(line.xz), .001);
	vec3 side = vec3(-line.z, 0., line.x) / far;
	float m = t * far;
	float loose = smoothstep(0., 9., m) * (1. - reaches * smoothstep(.82, 1., t));
	// Each strand at its own pace, so that they never plait like a rope.
	float turn = m * (.27 + .11 * strand) - TIME * (.55 + .12 * strand) + strand * 2.3 + sin(m * .13 + strand) * 1.2;
	float wide = .20 + .26 * (.5 + .5 * sin(m * .19 + strand * 1.9 - TIME * .37));
	float sway = sin(m * .21 - TIME * .50) * .95 + sin(m * .083 + TIME * .31) * 1.1;
	vec3 p = from + line * t;
	p.y = ground(t) + mix(1.05, .30 + .75 * (1. - reaches), smoothstep(.75, 1., t));
	p += side * (sway + sin(turn) * wide) * loose;
	p.y += (cos(turn) * wide * .7 + sin(m * .33 - TIME * .7) * .28) * loose;
	return p;
}

void vertex() {
	mote = step(7.5, UV2.x);
	sheet = step(UV2.x, .5);
	seed = fract(UV2.x * .6180339);
	float t = UV.x;
	float strand = UV2.x;
	if (mote > .5) {
		t = fract(seed + TIME * (.035 + .03 * fract(UV2.x * .377)));
		strand = floor(fract(UV2.x * .754) * 3.);
	}
	along = t;
	across = UV.y;
	vec3 here = way(t, strand);
	if (mote > .5) {
		float w = .055 + .07 * fract(UV2.x * .911);
		here += (sin(TIME * .9 + UV2.x * 5.) * vec3(.25, .3, .2));
		// A little longer than wide, along the thread.
		vec3 on = normalize(way(t + .01, strand) - way(t, strand));
		vec3 broad = normalize(cross(on, CAMERA_POSITION_WORLD - here));
		VERTEX = here + (on * (UV.x * 2. - 1.) * 1.9 + broad * UV.y) * w * 1.5;
		across = length(vec2(UV.x * 2. - 1., UV.y));
	} else {
		vec3 on = way(t + .006, strand) - here;
		vec3 broad = normalize(cross(on, CAMERA_POSITION_WORLD - here));
		VERTEX = here + broad * UV.y * (strand < .5 ? .62 + .22 * sin(t * 9. - TIME * .8) : .21 + .06 * sin(t * 30. - TIME * 1.6 + strand));
	}
}

void fragment() {
	float ends = smoothstep(0., .05, along) * mix(1. - smoothstep(.45, 1., along), 1., reaches);
	vec3 silver = vec3(.72, .82, 1.);
	vec3 blue = vec3(.17, .29, .86);
	float light;
	vec3 tint;
	if (mote > .5) {
		// UV runs over the little card here.
		float d = length(vec2(UV.x * 2. - 1., UV.y));
		light = pow(max(0., 1. - d), 2.2) * (.6 + .4 * sin(TIME * 2.3 + seed * 40.));
		tint = mix(blue, silver, light);
		light *= 1.5;
	} else {
		float d = abs(across);
		// Brightness runs along it, towards the body.
		float run = .5 + .28 * sin(along * 17. - TIME * 1.5 + seed * 6.) + .22 * sin(along * 41. - TIME * 2.6 + seed * 9.);
		float haze = exp(-d * d * 4.5) * (1. - d * d);
		if (sheet > .5) {
			// The broadest is a veil: folds of light with hardly an edge.
			float fold = .5 + .5 * sin(across * 5. + sin(along * 13. - TIME * .9) * 2.4);
			light = haze * (.10 + .20 * fold * run);
			tint = mix(blue, silver, .25 + .5 * fold * run);
		} else {
			float heart = exp(-d * d * 34.);
			light = heart * (.10 + .62 * run) + haze * .15;
			tint = mix(blue, silver, clamp(heart * .5 + run * .5, 0., 1.));
		}
	}
	ALBEDO = tint * light * ends * shown;
	ALPHA = 1.;
	TONE_ADDED
}
