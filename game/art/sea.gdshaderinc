// How water looks, the same near (world/water.gdshader), under it
// (world/ground.gdshader) and far away (art/vista.gdshader, art/beyond.gdshader).
//
// Three things make up the look (0.54): the surface mirrors the sky, more so at
// a slant; below it light is lost with depth, red first; and what remains is
// the water's own colour. daylight.gd and sea.gd set the shared values.
global uniform vec3 air_haze;    // the sky at the horizon
global uniform vec3 air_zenith;  // and overhead
global uniform vec3 air_dim;     // light from all round
global uniform vec3 air_lamp;    // the sun's, or the moon's
global uniform vec3 air_toward;  // and where it stands
global uniform vec3 air_sun;     // the low sun or moon painted in the sky
global uniform vec3 air_road;    // its road across the water
global uniform vec4 air_moon;    // the moon as the water mirrors it, and how bright
global uniform float air_age;    // its phase: 0 new, PI full, TAU new again
global uniform float air_cover;  // how much of the sky is cloud, 0 to 1 (skies.gd)
global uniform vec4 sea_state;   // seconds, tide (0 to 1), swell, metres it runs south past a ship under way
uniform sampler2D waves : repeat_enable, filter_linear;          // art/waves.gdshader
uniform sampler2D foam : repeat_enable, filter_linear_mipmap;    // tools/water_textures.py

const float LONG_TILE = 17.;    // metres the longer waves' picture covers
const float SHORT_TILE = 4.3;   // and the ripples'
const vec3 DEEP = vec3(.030, .215, .270);
const vec3 GREEN = vec3(.095, .385, .350);
const vec3 BROOK = vec3(.075, .270, .225);
const mat2 ASKEW = mat2(vec2(.829, .559), vec2(-.559, .829));

// The light on something level, or leaning toward up, as the renderer's own
// lamps would give it. It adds a shadowed sun to the fill on the screen, where
// strength counts by its 2.2nd root (daylight.gd has taken the lamps' already).
vec3 daylit(vec3 up) {
	return air_dim + air_lamp * pow(max(dot(up, air_toward), 0.), .4545);
}

// The colour of deep water. After dark it is lighter for its light, or the
// dark shapes of fish (making/fishing_marks.gdshader) would be lost in it.
vec3 deep_water() {
	return mix(vec3(.045, .365, .365), DEEP, smoothstep(.30, .48, air_dim.g));
}

// Slopes of the surface, east and south. x scales the longer waves, y the
// ripples. What is too fine for the screen is left out: span is a pixel's
// width in metres.
vec2 wave_slopes(vec2 p, vec2 strength, float span) {
	vec2 s = vec2(0.);
	p.y -= sea_state.w;
	strength *= vec2(1. - smoothstep(.3, 1.6, span), 1. - smoothstep(.05, .30, span));
	if (strength.x > .003) {
		s += (texture(waves, p / LONG_TILE).rg - .5) * strength.x;
		s += (texture(waves, ASKEW * p / (LONG_TILE * 1.63) + .31).rg - .5) * ASKEW * strength.x * .8;
	}
	if (strength.y > .003) {
		s += (texture(waves, p / SHORT_TILE).ba - .5) * strength.y;
		s += (texture(waves, ASKEW * p / (SHORT_TILE * 1.47) + .17).ba - .5) * ASKEW * strength.y * .8;
	}
	return s;
}

vec3 leaning(vec2 slope) {
	return normalize(vec3(-slope.x, 1., -slope.y));
}

// How much of the sky a surface shows. Real water shows 2 in 100 seen from
// straight above; from the play camera that reads as nothing, so this is more.
// rough: a choppy sea turns many small faces toward the eye, so even far off
// it keeps its own colour.
float mirror(vec3 up, vec3 from, float rough) {
	float facing_ = clamp(-dot(up, from), 0., 1.);
	return .08 + mix(.82, .46, rough) * pow(1. - facing_, 3.);
}

// One channel of the clouds' picture, read through a cubic filter: the water
// enlarges it so far that the usual one would show its pixels.
float cloud_at(vec2 uv, float blur) {
	vec2 size = vec2(textureSize(foam, 0)) * exp2(-blur);
	vec2 at = uv * size - .5;
	vec2 f = fract(at);
	at -= f;
	vec2 g = 1. - f;
	vec2 w0 = g * g * g / 6.;
	vec2 w1 = 2. / 3. - f * f * (2. - f) * .5;
	vec2 w2 = 2. / 3. - g * g * (2. - g) * .5;
	vec2 w3 = f * f * f / 6.;
	vec2 near = w0 + w1;
	vec2 a = (at - .5 + w1 / near) / size;
	vec2 b = (at + 1.5 + w3 / (w2 + w3)) / size;
	return mix(mix(textureLod(foam, b, blur).b, textureLod(foam, vec2(a.x, b.y), blur).b, near.x),
		mix(textureLod(foam, vec2(b.x, a.y), blur).b, textureLod(foam, a, blur).b, near.x), near.y);
}

// The sky in the direction the water sends the eye: haze low down, clear
// above, clouds drifting over, and the moon with its phase by night.
// at_moon is where that same ripple would send the eye for the moon: it is small and
// bright, and breaks up on water that still shows whole clouds.
vec3 mirrored_sky_and_moon(vec3 to, vec3 at_moon, float blur) {
	to.y = abs(to.y);
	at_moon.y = abs(at_moon.y);
	vec3 air = mix(air_haze, air_zenith, smoothstep(.05, .85, to.y));
	vec2 at = to.xz / (to.y + .25) * .42 + vec2(sea_state.x * .0011, sea_state.x * .0004);
	float cloud = cloud_at(at, blur) * .72 + textureLod(foam, at * 2.7 + .4, blur).b * .28;
	// Low over the horizon they run together into the haze.
	// The more of the sky they cover the lower the bar (skies.gd, 0.59).
	float cover = air_cover * air_cover;
	cloud = smoothstep(.45 - .50 * cover, .70 - .45 * cover, cloud) * mix(mix(.14, 1., cover), 1., smoothstep(.12, .42, to.y));
	vec3 white = min(air_dim * .75 + air_lamp * .75, vec3(1.15)) * (1. - .22 * cover);
	air = mix(air, white, cloud * .92);
	if (air_moon.w > .004) {
		vec3 across = normalize(cross(air_moon.xyz, vec3(0., 1., 0.)));
		vec2 q = vec2(dot(at_moon, across), dot(at_moon, cross(across, air_moon.xyz))) / .026;
		float r = dot(q, q);
		air += vec3(.42, .55, .80) * air_moon.w * (1. - cover) * (exp(-r * .045) * .55 + exp(-r * .35) * 1.6) * (1. - cloud * .4);
		if (r < 1.3) {
			vec3 ball = vec3(q, sqrt(max(1. - r, 0.)));
			float lit = smoothstep(-.06, .22, dot(ball, vec3(sin(air_age), 0., -cos(air_age))));
			float seas = textureLod(foam, q * .06 + .2, 1.).a;
			// It outshines all else up there, so even the little that water
			// sends back of it is bright. More would be a white hole in the lake.
			air = mix(air, vec3(4.5, 4.7, 4.7) * mix(1., .72, smoothstep(.45, .8, seas)), lit * (1. - smoothstep(.15, 1.25, r)) * min(air_moon.w * 1.6, 1.) * (1. - cloud * .45) * (1. - cover));
		}
	}
	return air;
}

vec3 mirrored_sky(vec3 to, float blur) {
	return mirrored_sky_and_moon(to, to, blur);
}

// Sparks of the sun or moon: only where a ripple happens to face it.
vec3 glitter(vec2 slope, vec3 from) {
	vec3 to = reflect(from, leaning(slope * 2.2));
	float near = dot(to, air_toward);
	return air_lamp * (smoothstep(.970, .996, near) * .9 + pow(max(near, 0.), 14.) * .16);
}

// Light lost on the way to the bed and back: red first.
vec3 through(float depth) {
	return exp(-depth * vec3(2.0, .62, .56));
}

// A low light's road across the water, broken into sparks nearby.
vec3 sea_road(vec2 slope, vec3 from, float span) {
	if (air_road.r + air_road.b < .01) return vec3(0.);
	float low = 1. - smoothstep(.16, .42, -from.y);
	if (low <= 0.) return vec3(0.);
	float along = dot(normalize(from.xz), normalize(air_sun.xz));
	// Narrow at the horizon, wider and more broken toward the shore.
	float road = smoothstep(mix(.9975, .982, smoothstep(.0, .2, -from.y)), 1., along);
	vec3 to = reflect(from, leaning(slope * 1.4));
	float spark = smoothstep(.10, .02, abs(to.y - air_sun.y - .10)) ;
	return air_road * road * mix(road, .25 + 1.3 * spark, smoothstep(1.2, .2, span)) * low;
}

// Deep water, all of it: what the far shaders draw, and what the near surface
// becomes in the distance. Already lit.
vec3 deep_sea(vec2 p, vec3 from, float span, float swell) {
	vec2 slope = wave_slopes(p, vec2(.8, .5) * swell, span);
	vec3 up = leaning(slope);
	// Gusts darken the water in broad patches, which is all that is left to
	// see once the waves are too far off.
	p.y -= sea_state.w;
	float gust = texture(foam, p * .0021 + sea_state.x * .0006).a * .6 + texture(foam, p * .0093 - sea_state.x * .0011).a * .4;
	float sky = mirror(leaning(slope * .7), from, 1.) * mix(1.1, .70, gust);
	vec3 body = mix(deep_water(), GREEN, .10 + .10 * gust) * daylit(up);
	vec3 seen = mix(body, mirrored_sky(reflect(from, leaning(slope * .30)), 2.), sky);
	return seen + glitter(slope, from) * .5 + sea_road(slope, from, span);
}
