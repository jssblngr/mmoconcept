// What the shaders here paint is colour as the eye sees it (sRGB). The Compatibility
// renderer takes it so, and mixes what one sees through in it as well. Mobile, which
// draws by Metal on Macs (docs/technical-architecture.md), wants amounts of light, and
// mixes those. Each spatial shader ends its fragment() with one or two of these words.
// For Compatibility they are nothing at all. No uniform here says source_color: for
// Mobile that would turn it into light before the painting is done.
//
//   TONE_PAINTED   ALBEDO of something solid, or lit
//   TONE_SHONE     EMISSION
//   TONE_LAID      ALBEDO and ALPHA of something unshaded that one sees through
//   TONE_LAID_LIT  the same, of something the light falls on
//   TONE_ADDED     ALBEDO for blend_add. Fade it there, not in ALPHA.
//   TONE_MELTED    ALBEDO and ALPHA for blend_premul_alpha
//   TONE_SHADED    ALBEDO for blend_mul. Mobile halves all it writes, to have room for what is
//                  brighter than white, so what multiplies has to be twice as much.
#ifndef TONE
#define TONE
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define TONE_PAINTED
#define TONE_SHONE
#define TONE_LAID
#define TONE_LAID_LIT
#define TONE_ADDED
#define TONE_MELTED
#define TONE_SHADED
#else
// The Compatibility renderer's own sum for it.
vec3 tone_light(vec3 c) {
	c = max(c, vec3(0.));
	return c * (c * (c * .305306011 + .682171111) + .012522878);
}
// Seen through, what is behind counts, and that isn't known here. The sums come out
// exactly for something dim behind it, and nearly for what is brighter.
const float TONE_DIM = .04;
const float TONE_BRIGHT = .42;
vec4 tone_through(vec3 on_dim, vec3 on_bright) {
	const float dim = .001612;
	const float bright = .148214;
	on_dim = tone_light(on_dim);
	on_bright = tone_light(on_bright);
	float left = clamp(dot(on_bright - on_dim, vec3(1. / 3.)) / (bright - dim), 0., 1.);
	return vec4(max(on_dim - left * dim, vec3(0.)), left);
}
vec4 tone_laid(vec3 c, float a) {
	vec4 t = tone_through(mix(vec3(TONE_DIM), c, a), mix(vec3(TONE_BRIGHT), c, a));
	return vec4(t.rgb / max(1. - t.a, .0001), 1. - t.a);
}
float tone_laid_lit(vec3 c, float a) {
	float mine = dot(c, vec3(1. / 3.)) * .8;
	mine = .3 + (mine < .3 ? min(mine - .3, -.05) : max(mine - .3, .05));
	vec3 l = tone_light(vec3(mix(.3, mine, a), mine, .3));
	return clamp((l.x - l.z) / (l.y - l.z), 0., 1.);
}
const float TONE_BEHIND = .22;
vec3 tone_added(vec3 c) {
	return tone_light(c + TONE_BEHIND) - tone_light(vec3(TONE_BEHIND));
}
#define TONE_PAINTED ALBEDO = tone_light(ALBEDO);
#define TONE_SHONE EMISSION = tone_light(EMISSION);
#define TONE_LAID { vec4 tone_ = tone_laid(ALBEDO, ALPHA); ALBEDO = tone_.rgb; ALPHA = tone_.a; }
#define TONE_LAID_LIT ALPHA = tone_laid_lit(ALBEDO, ALPHA); ALBEDO = tone_light(ALBEDO);
#define TONE_ADDED ALBEDO = tone_added(ALBEDO);
#define TONE_MELTED { vec4 tone_ = tone_through(ALBEDO + TONE_DIM * (1. - ALPHA), ALBEDO + TONE_BRIGHT * (1. - ALPHA)); ALBEDO = tone_.rgb; ALPHA = 1. - tone_.a; }
#if CURRENT_RENDERER == RENDERER_MOBILE
#define TONE_SHADED ALBEDO = tone_light(ALBEDO) * 2.;
#else
#define TONE_SHADED TONE_PAINTED
#endif
#endif
#endif
