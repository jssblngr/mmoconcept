// What the weather leaves on the world (0.59): snow, wet ground, the shadows
// of clouds and the leaves of the season. The same sums as weather.gd, so that
// what is drawn is what is walked on; change both together (tests/weather.gd
// compares the numbers). skies.gd sets every value here.
//
// Snow is kept for eight coldnesses two degrees apart. Any place works out how
// cold it is from how far north and how high it lies, and looks up its own.
global uniform vec4 snow_low;    // centimetres where it is 2, 4, 6 and 8 degrees colder
global uniform vec4 snow_high;   // and 10, 12, 14 and 16
global uniform vec4 cloud_cast;  // xy how far the clouds have gone (metres east, south), z the edge of a cloud, w how dark its shadow
global uniform vec4 year_state;  // x leaves turned, y leaves gone, z grass faded, w wet ground
global uniform vec4 sky_state;   // x cloud cover, y rain here, z snowfall here, w the shade the traveller stands in

const float COLDER_N[7] = float[7](5176., 5420., 7000., 7560., 7720., 8800., 10752.);
const float COLDER_C[7] = float[7](0., 2.8, 3.6, 4.6, 8., 8.5, 9.4);

// Degrees colder than the shore at Pebblewick: south is world z, up world y.
float coldness(float south_, float high_) {
	float n = -south_;
	if (n <= COLDER_N[0]) return 0.;
	float c = 0.;
	for (int i = 1; i < 7; i++) c += (COLDER_C[i] - COLDER_C[i - 1]) * clamp((n - COLDER_N[i - 1]) / (COLDER_N[i] - COLDER_N[i - 1]), 0., 1.);
	return c + max(high_ - 20., 0.) / 14. * smoothstep(COLDER_N[0], COLDER_N[1], n);
}

float by_cold(vec4 low_, vec4 high_, float c) {
	float x = c * .5;
	return dot(low_ - vec4(0., low_.xyz), clamp(x - vec4(0., 1., 2., 3.), 0., 1.))
		+ dot(high_ - vec4(low_.w, high_.xyz), clamp(x - vec4(4., 5., 6., 7.), 0., 1.));
}

// Where the ground is warm no snow lies: round the houses of Sinners Refuge and at the
// Kettles, east and south (weather.gd WARM is the same). 0 there, 1 everywhere else.
float bare_ground(vec2 xz) {
	return smoothstep(58., 92., length((xz - vec2(6110., -9640.)) * vec2(1., 1.1))) * smoothstep(17., 34., length(xz - vec2(5870., -9783.)));
}

// Centimetres of snow lying at a place.
float snow_lying(vec3 at) {
	if (snow_high.w <= 0. || -at.z <= COLDER_N[0]) return 0.;
	return by_cold(snow_low, snow_high, coldness(at.z, at.y)) * bare_ground(at.xz);
}

// ------------------------------------------------------------ clouds

// Whole numbers all the way, so that a graphics card and skies.gd agree on
// where every cloud is.
float cloud_draw(vec2 cell) {
	vec2 m = mod(cell, 289.);
	float a = mod((34. * m.x + 1.) * m.x, 289.) + m.y;
	return mod((34. * a + 1.) * a, 289.) / 289.;
}

float cloud_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3. - 2. * f);
	return mix(mix(cloud_draw(i), cloud_draw(i + vec2(1., 0.)), f.x),
		mix(cloud_draw(i + vec2(0., 1.)), cloud_draw(i + vec2(1., 1.)), f.x), f.y);
}

// How deep in the shadow of a cloud a place lies, 0 to 1.
float cloud_shade(vec2 xz) {
	vec2 p = xz - cloud_cast.xy;
	float n = cloud_noise(p / 96.) * .66 + cloud_noise(p / 37. + 19.) * .34;
	return smoothstep(cloud_cast.z - .07, cloud_cast.z + .09, n);
}

// The renderer's one sun already has the light of the place the traveller is
// in (daylight.gd). This is how much brighter or darker the light is here.
float cloud_light(vec2 xz) {
	if (cloud_cast.w < .01) return 1.;
	return (1. - cloud_cast.w * cloud_shade(xz)) / (1. - cloud_cast.w * sky_state.w);
}

// ------------------------------------------------------------ snow

// How much of a surface the snow hides. deep_ in centimetres; rough_ is where
// the surface stands up through it, 0 to 1; up_ how far it looks to the sky.
float snow_cover(float deep_, float rough_, float up_) {
	float lies = smoothstep(.42, .80, up_ + (rough_ - .5) * .18);
	return smoothstep(0., .55, deep_ * .16 - rough_ * .85 + .08) * lies;
}

// The snow itself: white where it is lit, blue in its hollows. It keeps below
// white, or the noon sun would leave no shape in it.
vec3 snow_color(float hollow) {
	return mix(vec3(.38, .45, .56), vec3(.62, .66, .73), hollow);
}

// ------------------------------------------------------------ rain

// Rings where drops strike, one to a square half a metre wide at a time.
float drips(vec2 p, float rain) {
	p *= 2.3;
	vec2 cell = floor(p);
	float pick = cloud_draw(cell);
	float turn = TIME * (1.3 + pick * .5) + pick * 7.;
	float age = fract(turn);
	vec2 at = vec2(cloud_draw(cell + floor(turn) * 3. + 5.), cloud_draw(cell + floor(turn) * 5. + 11.)) * .5 + .25;
	float ring = abs(length(p - cell - at) - age * .26);
	return smoothstep(.055, .0, ring) * (1. - age) * step(cloud_draw(cell + floor(turn)), rain * 1.1);
}

// ------------------------------------------------------------ puddles

// How low the ground lies, for water to stand in: hollows a few strides wide,
// more of them in some places than in others. No height tells of them, they are
// made up here and in skies.gd the same way, so that a foot splashes where the
// water is seen. Turned, or their edges would follow the grid of the noise.
float puddle_bed(vec2 xz) {
	vec2 p = vec2(xz.x * .82 + xz.y * .57, xz.y * .82 - xz.x * .57);
	return cloud_noise(p / 2.9) * .52 + cloud_noise(p / 1.3 + 31.) * .20 + cloud_noise(p / 26. + 7.) * .28;
}

// Where the water comes to: the wetter the lower, so they fill from the middle
// and dry from the edge, and the last are the deepest.
float puddle_edge(float wet_) {
	return mix(.84, .635, pow(clamp(wet_ * 1.06 - .06, 0., 1.), .6));
}

// ------------------------------------------------------------ ice

global uniform vec4 ice_low;     // centimetres of ice along the shore of a lake
global uniform vec4 ice_high;
global uniform vec4 drift_low;   // centimetres of snow lying on a lake frozen over
global uniform vec4 drift_high;

// How much of still water is under ice. out_ in metres from the shore, frayed
// by rough_ (0 to 1). First a rim that widens, then all of it at once, just as
// it comes to bear a traveller (weather.gd BEARS).
float ice_over(float ice_, float out_, float rough_) {
	if (ice_ <= .5) return 0.;
	float wide = 24. * pow(ice_ / 22., 3.) + max(ice_ - 21.5, 0.) * 40.;
	return smoothstep(.0, .35, wide * mix(.45, 1.25, rough_) - out_);
}
