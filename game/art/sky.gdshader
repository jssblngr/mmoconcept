shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, depth_draw_never, shadows_disabled;
#include "res://art/tone.gdshaderinc"
// A plain sky round the camera (vista.gd): haze at the horizon, clearing
// upward. Only seen when the camera lifts on high ground. Since 0.43 its
// colours, the setting sun, the moon and the stars follow the hour, and since
// 0.46 the moon shows its phase (daylight.gd sets every uniform). The stars are
// a mesh of their own in front of it (star_signs.gd).
#include "res://art/high_cloud.gdshaderinc"
uniform vec3 haze = vec3(.76, .83, .85);
uniform vec3 zenith = vec3(.44, .61, .78);
uniform vec3 sun = vec3(0., 1., 0.);
uniform vec3 moon = vec3(0., 1., 0.);
uniform float age = 3.14159;    // the moon's: 0 new, PI full, TAU new again
uniform float moonlight = 1.;   // how much of its face is lit
uniform float night = 0.;
uniform float glow = 0.;
uniform float cover = 0.;       // cloud over all of it (skies.gd)
varying vec3 direction;

void vertex() {
	direction = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz;
}

void fragment() {
	vec3 d = normalize(direction);
	vec3 air = mix(haze, zenith, smoothstep(0.0, .45, d.y));
	// Low sun: a wide warm band along the horizon, brightest where it sets.
	float near_sun = max(dot(d, sun), 0.);
	float low = 1. - smoothstep(-.02, .22, d.y);
	air = mix(air, vec3(1., .56, .27), glow * low * pow(near_sun, 6.) * .75);
	air += vec3(1., .72, .42) * glow * pow(near_sun, 220.) * .55;
	air = mix(air, vec3(1., .93, .74), smoothstep(.99968, .9998, near_sun) * (1. - night) * step(0., d.y));
	// Long thin clouds low over the horizon, lit from beneath by a low sun.
	float lid = cover * cover;
	float cloud = wisps(d, lid, TIME);
	vec3 lit = mix(vec3(.93, .94, .95), mix(vec3(.62, .34, .38), vec3(1., .62, .38), pow(near_sun, 14.)), glow);
	lit = mix(lit, haze * 1.04, lid);
	air = mix(air, mix(lit, haze * .55, night), min(cloud * .62, 1.));
	if (night > .01) {
		// Where on the moon's face this is: 1 at its edge, lit from the right
		// while it grows and from the left as it goes.
		vec3 across = normalize(cross(moon, vec3(0., 1., 0.)));
		vec2 q = vec2(dot(d, across), dot(d, cross(across, moon))) / .0205;
		float r = length(q);
		float face = (1. - smoothstep(.95, 1.03, r)) * step(0., dot(d, moon));
		float up = smoothstep(.25, .9, night);
		up *= 1. - smoothstep(.25, .85, cover);
		float near_moon = max(dot(d, moon), 0.);
		air += vec3(.45, .55, .8) * up * moonlight * (pow(near_moon, 90.) * .22 * smoothstep(-.01, .05, d.y) + pow(near_moon, 1400.) * .25);
		if (face > 0.) {
			vec3 round_ = vec3(q, sqrt(max(1. - r * r, 0.)));
			float lit_side = smoothstep(-.04, .16, dot(round_, vec3(sin(age), 0., -cos(age))));
			float seas = drift(q * 1.3 + 4.) * .55 + drift(q * 2.9 + 9.) * .3 + drift(q * 6.7 + 2.) * .15;
			vec3 stone = vec3(.93, .95, 1.) * mix(1., .80, smoothstep(.42, .72, seas));
			// Its dark side is a shade paler than the sky it hides.
			air = mix(air, mix(zenith * 1.25 + vec3(.012, .016, .026), stone, lit_side), face * up);
		}
	}
	ALBEDO = air;
	TONE_PAINTED
}
