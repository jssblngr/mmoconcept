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
uniform sampler2D shingle : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D glare : repeat_enable, filter_linear; // art/waves.gdshader
#include "res://world/room.gdshaderinc"
uniform float dim = 1.0;
uniform float pixel_size = 1.0;
varying vec2 local;
varying vec3 world;
varying vec3 facing;
#include "res://art/patches.gdshaderinc"
#include "res://art/water.gdshaderinc"
#include "res://art/cliff.gdshaderinc"

// How far the water's surface stands over the ground here.
varying float over;

void vertex() {
	local = UV;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
	// The ground pictures say where the water's surface lies when it is low.
	// The bed is laid under that, and water.gdshader draws the surface.
	int k = int(texelFetch(kinds, clamp(ivec2(UV / pixel_size), ivec2(0), textureSize(kinds, 0) - 1), 0).r * 255. / 40. + .5);
	vec4 here = trusting(water_at(world.xz), k == 4 || k == 6 ? 1. : 0., k == 5 ? 1. : 0.);
	over = 0.;
	if (world.y < 1. || here.z > 0.) {
		float lively = 1. - smoothstep(55., 95., distance(world, CAMERA_POSITION_WORLD));
		float drop = bed_drop(here);
		over = water_level(world.y, here, world.xz, lively) - world.y + drop;
		VERTEX.y -= drop;
		world.y -= drop;
	}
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
vec4 surface(int k, vec2 field, vec2 dx, vec2 dy, float span) {
	float g = textureGrad(grain, field * .09, dx * .09, dy * .09).r;
	float fine = textureGrad(grain, field * .6, dx * .6, dy * .6).r;
	if (k == 4 || k == 6) {
		// The bed: rounded shingle, with sand lying over it in drifts.
		vec3 stone = textureGrad(shingle, field * .37, dx * .37, dy * .37).rgb;
		vec3 silt = mix(vec3(.34, .29, .20), vec3(.60, .52, .37), smoothstep(.25, .75, g)) * (.86 + .24 * fine);
		float drift = smoothstep(.40, .62, textureGrad(grain, field * .055, dx * .055, dy * .055).r + .25 * (.45 - stone.g));
		return vec4(mix(stone * vec3(1.18, 1.10, .92), silt, drift), .30);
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
	vec4 here = water_at(world.xz);
	float under = max(over, 0.);
	vec2 slope = vec2(0.);
	if (under > .02) {
		// Seen through moving water, everything on the bed wavers.
		slope = wave_slopes(world.xz, vec2(.35, .8), span);
		field += slope * vec2(1., -1.) * min(under, 1.6) * .42;
	}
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
	vec3 color = vec3(0.);
	float total = 0.;
	for (int k = 0; k < 7; k++) {
		if (share[k] < .015) continue;
		vec4 s = surface(k, field, dx, dy, span);
		float w = share[k] * (.35 + s.w);
		w *= w;
		w *= w;
		color += s.rgb * w;
		total += w;
	}
	color /= total;
	color *= mix(patch_tint(world.xz), vec3(.96), water);
	float rough = 1.;
	float shine = .2;

	float open = max(here.w, 0.);
	float tide = tidal(here.w);
	// The painted ground has the last word (trusting, in water.gdshaderinc).
	float shore = trusting(here, water, share[5]).z;
	if (water > .02 || shore > -FLOOD * tide - (RUNUP + 1.4) * open - 4.5) {
		vec2 torn = vec2(texture(foam, world.xz * .061).a, texture(foam, world.xz * .17 + .3).b);
		float still = shore + FLOOD * sea_state.y * tide;
		float edge = water_edge(still, world.xz, open, torn);
		// Sand stays dark where a wave has just been, and damp to the tide mark.
		float damp = smoothstep(-(RUNUP + 1.2) * open - .9, -(RUNUP - 1.6) * open - .2, still + torn.x - .5) * tide;
		damp = max(damp, smoothstep(-.95, -.05, edge));
		color *= mix(vec3(1.), mix(vec3(.74, .70, .65), vec3(.60, .56, .52), tide), damp);
		rough = mix(rough, .38, damp * tide);
		shine = mix(shine, .5, damp * tide);
		// What the last high water left behind: a broken line of weed.
		float weed = open * smoothstep(1.1, .1, abs(shore + FLOOD + 2.6 + wander.x * 3.)) * smoothstep(.40, .62, texture(foam, world.xz * .21 + .5).r) * smoothstep(.42, .60, texture(foam, world.xz * .083).a);
		color = mix(color, vec3(.20, .17, .09), clamp(weed, 0., .75) * (1. - water));

		float depth = max(under, max(edge, 0.) * .045);
		if (depth > .004) {
			// Down to the bed and back up to the eye.
			vec3 clear = through(depth * 1.7);
			// Ripples gather the light into a net that plays over the bed.
			float play = smoothstep(.03, .45, depth) * exp(-depth * .6) * (1. - smoothstep(.05, .22, span)) * min(air_lamp.g * 1.3, 1.);
			if (play > .01) {
				vec2 at = world.xz + air_toward.xz * depth / max(air_toward.y, .3);
				vec2 net = vec2(textureLod(glare, at / SHORT_TILE, 0.).r, textureLod(glare, ASKEW * at / (SHORT_TILE * 1.47) + .17, 0.).g);
				color *= 1. + (net.x + net.y + net.x * net.y * 5. - .82) * play;
			}
			vec3 body = water_body(depth, here);
			color = color * clear + body * (1. - clear);
			rough = mix(rough, 1., smoothstep(.0, .1, depth));
			shine = mix(shine, .0, smoothstep(.0, .1, depth));
		}
	}
	ALBEDO = color * dim;
	ROUGHNESS = rough;
	SPECULAR = shine;
}
