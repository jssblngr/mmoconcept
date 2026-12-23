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
#include "res://art/water.gdshaderinc"
#include "res://art/cliff.gdshaderinc"

void vertex() {
	local = UV;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
	// The ground is laid at low tide. The sea lifts its own surface here, and
	// lies still in the distance, where vista.gd takes over.
	vec4 here = water_at(world.xz);
	if (PROJECTION_MATRIX[3][3] == 0.) {
		float lively = 1. - smoothstep(55., 95., distance(world, CAMERA_POSITION_WORLD));
		float lift = water_level(world.y, here, world.xz, lively) - world.y;
		VERTEX.y += lift;
		world.y += lift;
	} else if (world.y < .1 && here.w > .01) {
		// The sun's shadow map, seen without perspective: hold the sea well
		// under itself, or waves would throw hard shadows on one another.
		VERTEX.y -= smoothstep(-10., -2., here.z);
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
		// The bed: sand and small stones. The water over it comes later.
		vec3 bed = mix(vec3(.50, .43, .30), vec3(.66, .57, .41), smoothstep(.3, .7, g)) * (.88 + .2 * fine);
		vec3 s = stones(field * 1.4, .22);
		return vec4(mix(bed, mix(vec3(.30, .29, .26), vec3(.52, .48, .41), s.y), smoothstep(.0, .25, s.x) * .8), .30);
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

	vec4 here = water_at(world.xz);
	float open = max(here.w, 0.);
	float tide = tidal(here.w);
	// The painted ground has the last word. Where someone has painted a new
	// pond or filled one in since the map was made, trust the paint.
	float shore = here.z;
	if (water > .8 && shore < -2.) shore = 6.;
	if (water < .2 && shore > 2.) shore = -9.;
	// Rock stands clear of the sea at its foot.
	shore -= 14. * share[5] * (1. - water);
	if (water > .02 || shore > -FLOOD * tide - (RUNUP + 1.4) * open - 4.5) {
		float ragged = fray.x + wander.y * 1.4;
		float still = shore + FLOOD * sea_state.y * tide;
		float reach = still + surf_runup(world.xz, open, ragged) + ragged * .9;
		// Pond and river edges stay where they were painted.
		reach = max(reach, (water - .5) * 1.6);
		// Sand stays dark where a wave has just been, and damp to the tide mark.
		float damp = smoothstep(-(RUNUP + 1.2) * open - .9, -(RUNUP - 1.6) * open - .2, still + ragged) * tide;
		damp = max(damp, smoothstep(-.75, -.1, reach));
		color *= mix(vec3(1.), vec3(.60, .57, .55), damp);
		rough = mix(rough, .42, damp * tide);
		// What the last high water left behind: a broken line of weed.
		float weed = open * smoothstep(.75, .0, abs(shore + FLOOD + 2.6 + wander.x * 3.)) * step(.5, texture(grain, field * .33).r + fray.y * .5);
		color = mix(color, vec3(.17, .15, .08), clamp(weed, 0., .8) * (1. - water));

		float wet = smoothstep(.0, .22, reach);
		if (wet > .003) {
			// Close by only: far off the sea must match vista.gd's.
			float near = 1. - smoothstep(60., 130., distance(world, CAMERA_POSITION_WORLD));
			vec3 from = normalize(world - CAMERA_POSITION_WORLD);
			float speed = length(here.xy);
			float river = smoothstep(.12, .5, speed);
			float ripple = sea_ripple(grain, field, dx, dy);
			float froth = textureGrad(grain, field * .23 - vec2(0., TIME * .02), dx * .3, dy * .3).r;
			float height = sea_height(still, world.xz, open);
			float depth = max(reach * .055, still * .10 + height * .5);
			vec3 body = deep_sea(ripple) * .96;
			float foam = 0.;
			vec2 rush = vec2(0.);
			if (open > .01) {
				float web = foam_web(grain, field + vec2(sin(TIME * .31), cos(TIME * .23)) * .5, dx, dy);
				foam = lace(web, surf_foam(still, world.xz, open));
				// The lip of each tongue as it slides up the sand.
				float lip = smoothstep(.0, .12, reach) * smoothstep(.75, .16, reach);
				foam = max(foam, lip * (.35 + .75 * froth) * smoothstep(.02, .3, open));
				// Light comes through the top of a wave about to break.
				body += vec3(.05, .16, .13) * smoothstep(.10, .42, height) * near;
				body *= 1. - .12 * smoothstep(.02, -.14, height) * near;
			} else {
				float lap = smoothstep(.0, .14, reach) * smoothstep(.62, .2, reach + .22 * sin(TIME * .9 + field.x * .3 + field.y * .2));
				foam = lap * (.25 + .6 * froth) * (1. - river * .4);
			}
			if (river > .0) {
				vec2 run = vec2(here.x, -here.y);
				vec3 streak = river_grain(grain, field, run, dx, dy);
				float quick = smoothstep(1.2, 3.6, speed);
				body = mix(body, mix(vec3(.035, .150, .160), vec3(.19, .41, .37), smoothstep(.18, .86, streak.x)), river);
				float torrent = clamp(-here.w * 1.15 + quick * .20, 0., 1.);
				foam = max(foam, lace(streak.x * .88 + (streak.y - .5) * .4, torrent * .72) * river);
				rush = vec2(-run.y, run.x) * vec2(1., -1.) / max(speed, .05) * streak.z * (.35 + .55 * quick) * river;
				depth = max(depth, .5 * river * smoothstep(0., 4., still));
			}
			vec3 clear = through(depth * 1.6);
			vec3 seen = color * clear + body * (1. - clear);
			foam *= mix(.88, .60, 1. - near) * wet;
			// Foam is thick and white in the middle, thin and sea-coloured at
			// its edges, with its own soft hollows.
			vec3 white = mix(vec3(.50, .63, .62), vec3(.80, .83, .78), smoothstep(.30, .95, foam * .6 + froth * .6));
			seen = mix(seen, white, clamp(foam, 0., .92));

			// The slope of the surface: waves by how they rise toward the
			// shore, the river by how its streaks lie, and ripples on top.
			float a = textureGrad(grain, field * .27 + TIME * vec2(.030, .012), dx * .27, dy * .27).r;
			float b = textureGrad(grain, field * .41 - TIME * vec2(.017, .026), dx * .41, dy * .41).r;
			vec2 slope = vec2(0.);
			if (open > .01 && near > .01) {
				vec2 out_ = vec2(water_at(world.xz + vec2(3., 0.)).z - water_at(world.xz - vec2(3., 0.)).z,
					water_at(world.xz + vec2(0., 3.)).z - water_at(world.xz - vec2(0., 3.)).z) / 6.;
				slope = out_ * (sea_height(still + .4, world.xz, open) - height) * 1.4;
			} else if (river > 0.) {
				slope = rush;
			}
			slope = clamp(slope, vec2(-.9), vec2(.9)) + (vec2(a, b) - .5) * .30 * smoothstep(.1, 1.5, still);
			vec3 up = normalize(vec3(-slope.x * near, 1., -slope.y * near));
			NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(up, 0.)).xyz, wet));
			float slant = pow(1. - clamp(dot(up, -from), 0., 1.), 5.) * .62 * wet * (1. - foam);
			seen *= 1. - slant;
			EMISSION = (air_haze * slant * .8 + sea_road(grain, field, dx, dy, from) * wet * (1. - foam)) * dim;
			color = mix(color, seen, wet);
			rough = mix(rough, mix(1., .32, (1. - foam) * near), wet);
			shine = mix(shine, mix(.1, .34, near), wet);
		}
	}
	ALBEDO = color * dim;
	ROUGHNESS = rough;
	SPECULAR = shine;
}
