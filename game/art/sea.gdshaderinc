// The sea, the same near and far (world/ground.gdshader, art/vista.gdshader,
// art/beyond.gdshader). daylight.gd sets these for the hour: the haze at the
// horizon, where the low sun (or the moon) stands, and the colour of its road
// across the water.
global uniform vec3 air_haze;
global uniform vec3 air_sun;
global uniform vec3 air_road;

// Deep water with two slow swells crossing. Ripple is 0 to 1.
vec3 deep_sea(float ripple) {
	return mix(vec3(.06, .25, .30), vec3(.11, .36, .39), smoothstep(.32, .68, ripple));
}

float sea_ripple(sampler2D noise, vec2 field, vec2 dx, vec2 dy) {
	float swell = textureGrad(noise, field * .05 + vec2(TIME * .012, TIME * .007), dx * .05, dy * .05).r;
	float chop = textureGrad(noise, field * .19 - vec2(TIME * .021, -TIME * .016), dx * .19, dy * .19).r;
	return swell * .62 + chop * .38;
}

// Water seen at a slant shows the sky. from: eye to water, in the world.
float sea_slant(vec3 from) {
	return pow(1. - clamp(-from.y, 0., 1.), 5.) * .62;
}

// A low light's road across the water, broken into sparks nearby.
vec3 sea_road(sampler2D noise, vec2 field, vec2 dx, vec2 dy, vec3 from) {
	if (air_road.r + air_road.b < .01) return vec3(0.);
	float along = dot(normalize(from.xz), normalize(air_sun.xz));
	float a = textureGrad(noise, field * vec2(.21, .33) + vec2(TIME * .03, 0.), dx * .33, dy * .33).r;
	float b = textureGrad(noise, field * vec2(.37, .57) - vec2(TIME * .022, TIME * .01), dx * .57, dy * .57).r;
	// Narrow at the horizon, wider and more broken toward the shore. Only
	// where the water is seen at a slant, not from the everyday view.
	float low = 1. - smoothstep(.16, .42, -from.y);
	float road = smoothstep(mix(.9975, .986, smoothstep(.0, .2, -from.y)), 1., along);
	float broken = smoothstep(.62, .40, (a + b) * .5 + .16 * road);
	return air_road * road * road * mix(1., .25, broken) * low;
}
