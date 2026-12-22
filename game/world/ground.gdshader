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
uniform sampler2D lanes : filter_linear, repeat_disable;
uniform sampler2D biome : filter_linear, repeat_disable, hint_default_transparent;
uniform sampler2DArray floors : source_color, filter_linear_mipmap, repeat_enable;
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

// One painted floor (tools/flora/paint_floors.py), 8 m across. It is laid
// twice, the second time turned and shifted, and the two trade places in
// broad patches so that no square of it can be picked out.
vec4 lay(float layer, vec2 field, vec2 dx, vec2 dy, float g) {
	const mat2 turn = mat2(vec2(.0958, .0680), vec2(-.0680, .0958));
	vec4 a = textureGrad(floors, vec3(field / 8., layer), dx / 8., dy / 8.);
	vec4 b = textureGrad(floors, vec3(turn * field + .37, layer), turn * dx, turn * dy);
	return mix(a, b, smoothstep(.38, .62, g + (b.a - a.a) * .28));
}

// How much of each region lies here: x broadleaf litter, y spruce needles,
// z marsh, w heath. The picture has north at the top and 8 m to a pixel. The
// edges wander, so nobody sees the pixels.
vec4 region_at(vec2 xz, float broad, float close) {
	vec2 size = vec2(textureSize(biome, 0));
	vec2 off = vec2(broad - .5, close - .5) * 22.;
	return texture(biome, vec2(xz.x + off.x, size.y * 8. + xz.y + off.y) / (size * 8.));
}

// Open ground: turf, and what lies over it in the woods, marsh and heath.
// `pools` tells where water stands in the peat.
vec4 region(vec2 field, vec2 dx, vec2 dy, float g, inout float pools) {
	float broad = textureGrad(grain, field * .021, dx * .021, dy * .021).r;
	float patchy = textureGrad(grain, field * .047 + .2, dx * .047, dy * .047).r;
	vec4 b = region_at(world.xz, broad, g);
	// Grass comes through in the lighter places of a wood.
	float glade = smoothstep(.50, .72, patchy) * .55;
	b *= vec4(1. - glade, 1. - glade * .8, 1., 1.);
	float share[6];
	share[0] = max(1. - dot(b, vec4(1.)), 0.) + .06;
	share[1] = b.x;
	share[2] = b.y;
	share[3] = b.z;
	share[4] = b.w;
	share[5] = (b.x * .40 + b.y * .70) * smoothstep(.48, .60, 1. - patchy) + b.z * .10;
	const float layers[6] = float[6](0., 1., 2., 3., 4., 7.);
	const vec3 tint[6] = vec3[6](vec3(1.12, .98, .86), vec3(.60, .70, .88), vec3(.80, .92, 1.02), vec3(1.10), vec3(1.0, .99, .96), vec3(1.12, 1.0, .90));
	vec4 sum = vec4(0.);
	float total = 0.;
	for (int i = 0; i < 6; i++) {
		if (share[i] < .05) continue;
		vec4 s = lay(layers[i], field, dx, dy, g);
		float w = share[i] * (.25 + s.a);
		w *= w;
		w *= w;
		sum += vec4(s.rgb * tint[i], s.a) * w;
		total += w;
		if (i == 3) pools = share[3] * smoothstep(.30, .16, s.a);
	}
	sum /= total;
	return vec4(sum.rgb, .42 + .5 * sum.a);
}

// Bare earth. A lane keeps two wheel ruts and a grassy crown: `lanes` holds
// the earth of the tile, blurred, whose slope over its curve is the distance
// to the middle of the lane. Wide yards are flat in it and get no ruts.
vec4 track(vec2 field, vec2 dx, vec2 dy, float g) {
	vec4 soil = lay(6., field, dx, dy, g);
	vec3 color = soil.rgb * vec3(1.02, .98, .94);
	vec2 px = 1. / vec2(textureSize(kinds, 0));
	vec2 uv = local / pixel_size * px;
	vec2 e = px * 1.5;
	float m = texture(lanes, uv).r;
	float r = texture(lanes, uv + vec2(e.x, 0.)).r, l = texture(lanes, uv - vec2(e.x, 0.)).r;
	float d = texture(lanes, uv + vec2(0., e.y)).r, u = texture(lanes, uv - vec2(0., e.y)).r;
	vec2 slope = vec2(r - l, d - u) / 3.;
	float curve = (4. * m - r - l - u - d) / 2.25;
	float loose = smoothstep(1.5, 5., min(min(uv.x, uv.y), min(1. - uv.x, 1. - uv.y)) / px.x);
	float lane = smoothstep(.010, .028, curve) * loose;
	float fine = textureGrad(grain, field * .33, dx * .33, dy * .33).r;
	float away = length(slope) / max(curve, .004) + (g - .5) * .5;
	float rut = exp(-pow((away - .95) / .30, 2.)) * lane * smoothstep(.25, .5, fine + .2);
	float crown = smoothstep(.55, .10, away) * lane;
	color *= 1. - .34 * rut;
	float verge = max(crown * .62, smoothstep(.62, .35, m) * .5);
	verge = smoothstep(.36, .60, verge + (fine - .5) * .9 + (g - .5) * .5) * .8;
	if (verge > .02) {
		vec4 b = region_at(world.xz, g, fine);
		float leafy = step(.45, max(b.x, b.y));
		vec4 grass = lay(leafy * (b.x > b.y ? 1. : 2.), field, dx, dy, g);
		color = mix(color, grass.rgb * mix(vec3(1.08, .95, .84), vec3(.62, .70, .84), leafy), verge * smoothstep(.2, .5, grass.a + .15));
	}
	return vec4(color, .38 + .3 * soil.a - .14 * rut);
}

// The colour of one kind, and in w how proud it stands where kinds meet.
vec4 surface(int k, vec2 field, vec2 dx, vec2 dy, float span, inout float pools) {
	float g = textureGrad(grain, field * .09, dx * .09, dy * .09).r;
	float fine = textureGrad(grain, field * .6, dx * .6, dy * .6).r;
	if (k == 4 || k == 6) {
		// The bed: sand and small stones. The water over it comes later.
		vec3 bed = mix(vec3(.50, .43, .30), vec3(.66, .57, .41), smoothstep(.3, .7, g)) * (.88 + .2 * fine);
		vec3 s = stones(field * 1.4, .22);
		return vec4(mix(bed, mix(vec3(.30, .29, .26), vec3(.52, .48, .41), s.y), smoothstep(.0, .25, s.x) * .8), .30);
	}
	if (k == 0) {
		return region(field, dx, dy, g, pools);
	} else if (k == 1) {
		return track(field, dx, dy, g);
	} else if (k == 2) {
		vec2 setts = vec2(abs(mod(field.x, 2.4) - 1.2) - .6, abs(mod(field.y, 12.) - 6.) - 15.);
		vec3 cobble = textureGrad(causeway, setts / 48. + .5, dx / 48., dy / 48.).rgb;
		// Moss in the joints here and there.
		float joint = smoothstep(.42, .22, dot(cobble, vec3(.33)));
		float moss = joint * smoothstep(.45, .62, g);
		return vec4(mix(cobble * vec3(.84, .77, .68), vec3(.22, .29, .12), moss * .7), .62 - .25 * joint);
	} else if (k == 3) {
		// Wind ripples, shells and dry weed; greyer and stonier here and there.
		vec4 sand = lay(5., field, dx, dy, g);
		float coarse = smoothstep(.52, .74, textureGrad(grain, field * .05 + .3, dx * .05, dy * .05).r);
		return vec4(sand.rgb * mix(vec3(.80, .77, .72), vec3(.66, .66, .64), coarse), .36 + .22 * sand.a);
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
	float pools = 0.;
	for (int k = 0; k < 7; k++) {
		if (share[k] < .015) continue;
		vec4 s = surface(k, field, dx, dy, span, pools);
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
	pools *= share[0];
	if (pools > .01) {
		color *= 1. - .35 * pools;
		rough = mix(1., .52, pools);
		shine = mix(.2, .34, pools);
		vec3 from = normalize(world - CAMERA_POSITION_WORLD);
		EMISSION = air_haze * pools * .10 * (1. + 3. * pow(1. - abs(from.y), 4.)) * dim;
	}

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
