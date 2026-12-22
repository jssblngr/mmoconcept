shader_type spatial;
render_mode cull_disabled;
// Ground of one workshop tile. kinds holds one painted pixel per metre
// (0 grass, 1 earth, 2 cobbles, 3 sand, 4 water, 5 cliff, 6 deck over water,
// stored as 40 × kind).
// Surfaces reuse the meadow's painting so tiles sit beside the old map.
//
// 0.43: where two kinds meet, the painted squares are smoothed over three
// pixels, the line is roughened, and the surface that stands proud at each
// point wins. Edges read as a trodden verge or a wandering shoreline rather
// than a blur. Steering, footing and collision still use the painted pixels.
uniform sampler2D kinds : filter_nearest, repeat_disable;
uniform sampler2D causeway : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
#include "res://world/room.gdshaderinc"
uniform float dim = 1.0;
uniform float pixel_size = 1.0;
varying vec2 local;
varying vec3 world;
varying vec3 facing;
#include "res://art/patches.gdshaderinc"
#include "res://art/sea.gdshaderinc"
#include "res://art/cliff.gdshaderinc"

void vertex() {
	local = UV;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
}

int kind_at(ivec2 p) {
	ivec2 sz = textureSize(kinds, 0) - ivec2(1);
	p = clamp(p, ivec2(0), sz);
	return int(texelFetch(kinds, p, 0).r * 255.0 / 40.0 + 0.5);
}

// Rounded stones, one per cell: x how far inside a stone, y its own shade,
// z which side faces the light.
vec3 stones(vec2 p, float keep) {
	vec2 cell = floor(p);
	vec3 best = vec3(0.);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 c = cell + vec2(float(x), float(y));
			float pick = patch_hash(c);
			if (pick > keep) continue;
			vec2 at = c + vec2(.25) + .5 * vec2(patch_hash(c + 7.3), patch_hash(c + 19.1));
			vec2 away = (p - at) * vec2(1., 1.25);
			float size = mix(.16, .4, patch_hash(c + 31.7));
			float inside = 1. - length(away) / size;
			if (inside > best.x) best = vec3(inside, patch_hash(c + 3.1), dot(away / size, vec2(-.7, .7)));
		}
	}
	return best;
}

// The colour of one kind, and in w how proud it stands where kinds meet.
vec4 surface(int k, vec2 field, vec2 dx, vec2 dy, float shoal, float span) {
	float g = textureGrad(grain, field * .09, dx * .09, dy * .09).r;
	float fine = textureGrad(grain, field * .6, dx * .6, dy * .6).r;
	if (k == 4 || k == 6) {
		// Pale and green in the shallows.
		float ripple = sea_ripple(grain, field, dx, dy);
		vec3 deep = deep_sea(ripple);
		vec3 shallow = mix(vec3(.20, .45, .42), vec3(.33, .58, .50), smoothstep(.3, .72, ripple));
		return vec4(mix(deep, shallow, shoal), .30);
	}
	vec2 meadow = abs(mod(field, vec2(17., 44.)) - vec2(8.5, 22.)) + vec2(12., 0.);
	vec3 turf = textureGrad(causeway, meadow / 48. + .5, dx / 48., dy / 48.).rgb;
	if (k == 0) {
		// Break up the mirrored meadow pattern with a second, oblique cut.
		vec2 crossfield = vec2(.67 * field.x + .42 * field.y, .67 * field.y - .42 * field.x);
		vec2 verge = abs(mod(crossfield, vec2(17., 44.)) - vec2(8.5, 22.)) + vec2(12., 0.);
		vec3 blades = textureGrad(causeway, verge / 48. + .5, dx / 48., dy / 48.).rgb;
		// Short strokes, leaning a little differently from place to place.
		float lean = (g - .5) * 1.6;
		vec2 comb = vec2(field.x + field.y * lean, field.y * .34) * 2.1;
		float stroke = textureGrad(grain, comb, dx * 2.1, dy * 2.1).r;
		float tip = smoothstep(.52, .74, stroke);
		float root = smoothstep(.5, .28, stroke);
		vec3 sward = mix(mix(turf, blades, .46), vec3(.30, .41, .17), .42);
		sward = sward * (1.02 + .16 * g) * (1. - .26 * root) + vec3(.13, .15, .035) * tip;
		return vec4(sward, .42 + .5 * stroke);
	} else if (k == 1) {
		float clods = textureGrad(grain, field * .37, dx * .37, dy * .37).r;
		vec3 soil = mix(vec3(.43, .335, .225), vec3(.58, .47, .33), smoothstep(.3, .7, clods)) * (.88 + .20 * g + .08 * fine);
		// Small stones, gathered here and there as traffic leaves them.
		vec3 s = stones(field * 2.7, .06 + .30 * smoothstep(.48, .66, g));
		float lit = smoothstep(.0, .30, s.x);
		vec3 rock = mix(vec3(.36, .32, .26), vec3(.55, .49, .40), s.y) * (.88 + .24 * s.z);
		soil *= 1. - .22 * smoothstep(-.35, .0, s.x) * (1. - lit);
		return vec4(mix(soil, rock, lit * .85), .38 + .2 * clods + .2 * lit);
	} else if (k == 2) {
		vec2 setts = vec2(abs(mod(field.x, 2.4) - 1.2) - .6, abs(mod(field.y, 12.) - 6.) - 15.);
		vec3 cobble = textureGrad(causeway, setts / 48. + .5, dx / 48., dy / 48.).rgb;
		// Moss in the joints here and there.
		float joint = smoothstep(.42, .22, dot(cobble, vec3(.33)));
		float moss = joint * smoothstep(.45, .62, g);
		return vec4(mix(cobble * vec3(.84, .77, .68), vec3(.22, .29, .12), moss * .7), .62 - .25 * joint);
	} else if (k == 3) {
		// Wind ripples, fading in and out, and a scatter of shell.
		float drift = textureGrad(grain, field * .03, dx * .03, dy * .03).r;
		float ridge = sin((field.x * .55 + field.y) * 7.5 + g * 9. + drift * 6.);
		float near = 1. - smoothstep(.02, .09, max(length(dx), length(dy)));
		vec3 sand = mix(vec3(.70, .59, .40), vec3(.83, .73, .53), smoothstep(.3, .7, g)) * (.90 + .16 * fine);
		sand *= 1. + .055 * ridge * smoothstep(.4, .62, drift) * near;
		vec3 s = stones(field * 1.9, .07);
		sand = mix(sand, mix(vec3(.60, .52, .44), vec3(.95, .90, .80), s.y) * (.95 + .2 * s.z), smoothstep(.0, .2, s.x));
		// Wet and dark along the water.
		sand *= mix(vec3(1.), vec3(.66, .63, .60), smoothstep(.25, .75, shoal));
		return vec4(sand, .40 + .16 * fine);
	}
	return cliff_face(grain, world, facing, span, .35);
}

void fragment() {
	if (over_room((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD)) discard;
	vec2 field = world.xz * vec2(1., -1.);
	vec2 dx = dFdx(field);
	vec2 dy = dFdy(field);
	float span = max(length(dFdx(world)), length(dFdy(world)));
	// Roughen the lines between kinds, but not where the next tile takes over.
	vec2 inner = min(local, vec2(textureSize(kinds, 0)) * pixel_size - local);
	float loose = smoothstep(0., 2.5, min(inner.x, inner.y));
	vec2 wander = vec2(textureGrad(grain, field * .13, dx * .13, dy * .13).r, textureGrad(grain, field * .13 + .43, dx * .13, dy * .13).r) - .5;
	vec2 fray = vec2(textureGrad(grain, field * .7, dx * .7, dy * .7).r, textureGrad(grain, field * .7 + .57, dx * .7, dy * .7).r) - .5;
	vec2 at = (local + (wander * 1.5 + fray * .55) * loose) / pixel_size;
	ivec2 mid = ivec2(floor(at));
	vec2 f = at - vec2(mid) - .5;
	vec3 wx = vec3(.5 * (.5 - f.x) * (.5 - f.x), .75 - f.x * f.x, .5 * (.5 + f.x) * (.5 + f.x));
	vec3 wy = vec3(.5 * (.5 - f.y) * (.5 - f.y), .75 - f.y * f.y, .5 * (.5 + f.y) * (.5 + f.y));
	float share[7] = float[7](0., 0., 0., 0., 0., 0., 0.);
	for (int y = 0; y < 3; y++) {
		for (int x = 0; x < 3; x++) {
			share[kind_at(mid + ivec2(x - 1, y - 1))] += wx[x] * wy[y];
		}
	}
	// Ground too steep for turf shows the rock beneath it.
	float bare = smoothstep(.80, .66, facing.y) * (share[0] + share[1] + share[3]);
	if (bare > .01) {
		float keep = 1. - smoothstep(.80, .66, facing.y);
		share[0] *= keep;
		share[1] *= keep;
		share[3] *= keep;
		share[5] += bare;
	}
	float water = share[4] + share[6];
	// How near the shore is, looked for a few metres around.
	float shoal = 0.;
	if (water > .01 || share[3] > .01) {
		float land = 0.;
		float sea = 0.;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * .7854;
			vec2 way = vec2(cos(a), sin(a));
			for (int r = 1; r <= 2; r++) {
				int k = kind_at(ivec2(floor(at + way * (float(r) * 2.4 - .4) / pixel_size)));
				bool wet = k == 4 || k == 6;
				land += wet ? 0. : 1.;
				sea += wet ? 1. : 0.;
			}
		}
		shoal = clamp((water > .5 ? land : sea) / 7., 0., 1.);
	}
	vec3 color = vec3(0.);
	float total = 0.;
	float wet = 0.;
	for (int k = 0; k < 7; k++) {
		if (share[k] < .015) continue;
		vec4 s = surface(k, field, dx, dy, shoal, span);
		float w = share[k] * (.35 + s.w);
		w *= w;
		w *= w;
		color += s.rgb * w;
		wet += (k == 4 || k == 6) ? w : 0.;
		total += w;
	}
	color /= total;
	wet /= total;
	float rough = 1.;
	vec3 tint = mix(patch_tint(world.xz), vec3(.96), wet);
	color *= tint;
	if (water > .02) {
		// The last of each wave: a soft bright edge that comes and goes, with
		// thin lines of foam drifting in behind it.
		float lace = textureGrad(grain, field * .21 + vec2(TIME * .015, 0.), dx * .21, dy * .21).r;
		float froth = textureGrad(grain, field * .8 - vec2(0., TIME * .03), dx * .8, dy * .8).r;
		float breath = .5 + .5 * sin(TIME * .55 + (field.x - field.y) * .07 + lace * 3.);
		float edge = water + (lace - .5) * .5 - .16 * breath;
		float foam = smoothstep(.22, .48, edge) * (1. - smoothstep(.50, .95, edge)) * (.55 + .6 * froth);
		float line = shoal * 2.6 + lace * 1.6 - TIME * .11;
		float second = smoothstep(.80, .97, sin(line * 6.283) * .5 + .5) * smoothstep(.12, .5, shoal) * smoothstep(.42, .58, froth) * wet;
		foam = clamp(foam * .8 + second * .34, 0., .85);
		color = mix(color, vec3(.84, .89, .84), foam);
		float a = textureGrad(grain, field * .27 + TIME * vec2(.030, .012), dx * .27, dy * .27).r;
		float b = textureGrad(grain, field * .41 - TIME * vec2(.017, .026), dx * .41, dy * .41).r;
		vec2 tilt = (vec2(a, b) - .5) * .42 * wet;
		// Close by only: far off the sea must match vista.gd's.
		float close = 1. - smoothstep(60., 130., distance(world, CAMERA_POSITION_WORLD));
		tilt *= close;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(tilt.x, 0., tilt.y, 0.)).xyz);
		vec3 from = normalize(world - CAMERA_POSITION_WORLD);
		float slant = sea_slant(from) * wet * (1. - foam);
		color *= 1. - slant;
		EMISSION = (air_haze * slant * .8 + sea_road(grain, field, dx, dy, from) * wet * (1. - foam)) * dim;
		rough = mix(1., .5, wet * (1. - foam) * close);
	}
	ALBEDO = color * dim;
	ROUGHNESS = rough;
	SPECULAR = .2 - .1 * wet;
}
