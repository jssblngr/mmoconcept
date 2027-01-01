shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// Where a game master comes and goes (passing.gd): dusk about one spot, the ground open
// on a night sky, and three rings. A box round it is drawn from the inside. For each
// point of it the depth picture says where in the world it is that one sees there
// (as in moonwater.gdshader), so it lies on whatever is there.
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 stands;
uniform vec2 right = vec2(1., 0.);   // where their right hand is: that side is the Sun's
uniform float clock = 0.;
uniform float dusk = 0.;             // how dark it is
uniform float hole = 0.;             // how far open
uniform float rings = 1.;            // m, how large they are
uniform float lines = 0.;            // and how bright
uniform float flash = 0.;
const float WIDE = .92;              // m from the middle to the edge when it is open
const float REACH = 5.2;             // m to where it is as light as ever
const vec3 SUN = vec3(1., .66, .22);
const vec3 MOON = vec3(.36, .56, 1.);
const vec3 STAR = vec3(.86, .88, 1.);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Stars on a floor far below the ground.
float stars(vec2 p, float cell) {
	vec2 c = floor(p / cell);
	vec2 middle = (c + .25 + .5 * vec2(hash(c + 17.), hash(c + 41.))) * cell;
	float size = mix(.014, .042, pow(hash(c + 73.), 3.));
	float far = length(p - middle);
	return step(.42, hash(c)) * smoothstep(size, size * .2, far) * (.7 + .3 * sin(TIME * 3. + hash(c + 5.) * 40.));
}

void fragment() {
	float depth = texture(depth_map, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, depth) * 2. - 1.;
#else
	vec3 ndc = vec3(SCREEN_UV * 2. - 1., depth);
#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.);
	vec3 seen = (INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.)).xyz;
	vec3 off = seen - stands;
	float flat_ = length(off.xz);
	float low = smoothstep(.34, .12, abs(off.y));
	// The colours of their coat: night over the spot, and the last of the sun where it ends.
	float far = length(off * vec3(1., .55, 1.)) / REACH;
	float dark = smoothstep(1., .12, far) * dusk;
	vec3 evening = mix(vec3(.030, .040, .130), vec3(.20, .07, .22), smoothstep(.10, .55, far));
	evening = mix(evening, vec3(.62, .25, .16), smoothstep(.45, .95, far));
	// It is round them that it gets dark, and not on them.
	float body = smoothstep(.80, .55, flat_) * smoothstep(.06, .40, off.y);
	float cover = dark * .74 * (1. - .80 * body);
	vec3 glow = vec3(0.);
	vec3 side = mix(MOON, SUN, smoothstep(-.45, .45, dot(off.xz, right) / max(flat_, .05)));
	float edge = WIDE * hole;
	if (hole > .01) {
		float in_ = smoothstep(.03, -.03, flat_ - edge) * low;
		// Where the line of sight comes to, a good way down.
		vec3 eye = PROJECTION_MATRIX[3][3] > .5 ? -INV_VIEW_MATRIX[2].xyz : normalize(seen - INV_VIEW_MATRIX[3].xyz);
		vec2 deep = (off + eye * (1.5 / max(.25, -eye.y))).xz;
		vec2 deeper = (off + eye * (3.4 / max(.25, -eye.y))).xz;
		vec3 night = mix(vec3(.012, .016, .055), vec3(.075, .050, .165), smoothstep(.2, 1., flat_ / WIDE));
		night += STAR * (stars(deep, .17) + .7 * stars(deeper + 9., .24));
		evening = mix(evening, night, in_);
		cover = mix(cover, 1., in_);
		float rim = flat_ - edge;
		float line = exp(-rim * rim * 900.) + .50 * exp(-abs(rim) * (rim < 0. ? 15. : 7.)) + .18 * exp(-max(rim, 0.) * 1.6);
		glow += side * line * low * smoothstep(0., .25, hole);
	}
	if (lines > .01) {
		// Linked as on their back: take away one and the other two fall apart.
		for (int i = 0; i < 3; i++) {
			float a = float(i) * TAU / 3. + .52 + clock * .7;
			vec2 from = off.xz - vec2(cos(a), sin(a)) * rings * .58;
			float d = length(from) - rings;
			vec3 own = i == 0 ? SUN : i == 1 ? MOON : STAR * .75;
			glow += own * (exp(-d * d * 1400.) * .85 + exp(-abs(d) * 14.) * .16) * lines * low;
		}
	}
	side = mix(MOON, SUN, smoothstep(-.7, .7, dot(off.xz, right)));
	glow += side * flash * (exp(-flat_ * flat_ * 1.1) * .9 + exp(-flat_ * flat_ * 9.)) * smoothstep(1.6, .1, abs(off.y)) * (1. - .65 * body);
	ALBEDO = evening * cover + glow;
	ALPHA = cover;
	TONE_MELTED
}
