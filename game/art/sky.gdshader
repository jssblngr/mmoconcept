shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, depth_draw_never, shadows_disabled;
// A plain sky round the camera (vista.gd): haze at the horizon, clearing
// upward. Only seen when the camera lifts on high ground. Since 0.43 its
// colours, the setting sun, the moon and the stars follow the hour
// (daylight.gd sets every uniform).
uniform vec3 haze : source_color = vec3(.76, .83, .85);
uniform vec3 zenith : source_color = vec3(.44, .61, .78);
uniform vec3 sun = vec3(0., 1., 0.);
uniform vec3 moon = vec3(0., 1., 0.);
uniform float night = 0.;
uniform float glow = 0.;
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
	vec2 c = vec2(atan(d.x, d.z) * 9. + TIME * .004, d.y * 95.);
	float cloud = drift(c) * .5 + drift(c * vec2(2.3, 1.9) + 11.) * .3 + drift(c * vec2(5.1, 3.7) + 5.) * .2;
	cloud = smoothstep(.50, .78, cloud) * smoothstep(.004, .03, d.y) * (1. - smoothstep(.16, .40, d.y));
	vec3 lit = mix(vec3(.93, .94, .95), mix(vec3(.62, .34, .38), vec3(1., .62, .38), pow(near_sun, 14.)), glow);
	air = mix(air, mix(lit, haze * .55, night), cloud * .62);
	if (night > .01) {
		vec3 cell = floor(d * 210.);
		float star = step(.992, speck(cell)) * (1. - smoothstep(.1, .5, length(fract(d * 210.) - .5)));
		air += vec3(.78, .86, 1.) * star * night * smoothstep(.004, .06, d.y) * (1. - cloud) * (.4 + .6 * speck(cell + 7.));
		float near_moon = max(dot(d, moon), 0.);
		float up = smoothstep(.55, 1., night);
		air += vec3(.45, .55, .8) * up * pow(near_moon, 90.) * .35;
		air = mix(air, vec3(.93, .95, 1.), smoothstep(.99972, .99982, near_moon) * up);
	}
	ALBEDO = air;
}
