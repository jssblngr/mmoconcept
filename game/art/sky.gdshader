shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, depth_draw_never, shadows_disabled;
// A plain sky round the camera (vista.gd): haze at the horizon, clearing
// upward. Only seen when the camera lifts on high ground. Since 0.43 its
// colours, the setting sun, the moon and the stars follow the hour, and since
// 0.46 the moon shows its phase (daylight.gd sets every uniform).
uniform vec3 haze : source_color = vec3(.76, .83, .85);
uniform vec3 zenith : source_color = vec3(.44, .61, .78);
uniform vec3 sun = vec3(0., 1., 0.);
uniform vec3 moon = vec3(0., 1., 0.);
uniform float age = 3.14159;    // the moon's: 0 new, PI full, TAU new again
uniform float moonlight = 1.;   // how much of its face is lit
uniform float night = 0.;
uniform float glow = 0.;
uniform mat3 heavens = mat3(1.);  // from the world to the sphere of the stars (star_signs.gd)
uniform float cover = 0.;       // cloud over all of it (skies.gd)
varying vec3 direction;

void vertex() {
	direction = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz;
}

float speck(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float drift(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(speck(vec3(i, 1.)), speck(vec3(i + vec2(1., 0.), 1.)), f.x),
		mix(speck(vec3(i + vec2(0., 1.), 1.)), speck(vec3(i + vec2(1., 1.), 1.)), f.x), f.y);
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
	// The angle starts over due south, where the camera never looks.
	vec2 c = vec2(atan(d.x, -d.z) * 9. + TIME * .004, d.y * 95.);
	float cloud = drift(c) * .5 + drift(c * vec2(2.3, 1.9) + 11.) * .3 + drift(c * vec2(5.1, 3.7) + 5.) * .2;
	float lid = cover * cover;
	cloud = smoothstep(.50 - .55 * lid, .78 - .42 * lid, cloud) * mix(smoothstep(.004, .03, d.y), 1., lid) * (1. - smoothstep(.16, .40, d.y) * (1. - lid));
	cloud *= mix(1., 1.5, lid);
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
		vec3 e = heavens * d * 210.;
		vec3 cell = floor(e);
		float star = step(mix(.986, .992, moonlight), speck(cell)) * (1. - smoothstep(.1, .5, length(fract(e) - .5)));
		air += vec3(.78, .86, 1.) * star * night * (1. - lid) * smoothstep(.004, .06, d.y) * (1. - cloud) * (1. - face) * (.4 + .6 * speck(cell + 7.));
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
}
