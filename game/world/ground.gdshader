shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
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
uniform sampler2D causeway : filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D shingle : repeat_enable, filter_linear_mipmap;
uniform sampler2D glare : repeat_enable, filter_linear; // art/waves.gdshader
uniform sampler2D lanes : filter_linear, repeat_disable;
uniform sampler2D biome : filter_linear, repeat_disable, hint_default_transparent;
uniform sampler2D stony : filter_linear, repeat_disable, hint_default_black; // tools/penobay/banks.py
uniform vec4 stony_box = vec4(0., 0., 1., 1.); // west, north, and how wide and deep
uniform sampler2DArray floors : filter_linear_mipmap, repeat_enable;
#include "res://world/room.gdshaderinc"
uniform float dim = 1.0;
uniform float pixel_size = 1.0;
varying vec2 local;
varying vec3 world;
varying vec3 facing;
#include "res://art/patches.gdshaderinc"
#include "res://art/water.gdshaderinc"
#include "res://art/cliff.gdshaderinc"
#include "res://art/weather.gdshaderinc"
#include "res://art/roofed.gdshaderinc"
#include "res://art/deep.gdshaderinc"

// How far the water's surface stands over the ground here.
varying float over;
varying float lying;    // centimetres of snow
varying float light;    // of the clouds' shadows

void vertex() {
	local = UV;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
	lying = snow_lying(world);
	light = cloud_light(world.xz);
	// The ground pictures say where the water's surface lies when it is low.
	// The bed is laid under that, and water.gdshader draws the surface.
	int k = int(texelFetch(kinds, clamp(ivec2(UV / pixel_size), ivec2(0), textureSize(kinds, 0) - 1), 0).r * 255. / 40. + .5);
	vec4 here = trusting(water_at(world.xz), k == 4 || k == 6 ? 1. : 0., k == 5 ? 1. : 0.);
	over = 0.;
	// A rock face is dry above the water's surface, and so is water's own ground where
	// the rock beside it lifts it (ground.gd, level_at_rock): the green ends in a line.
	float stands = world.y;
	bool proud = (k == 5 && stands > .6 || k == 4 && stands > .1) && stands < 6.;
	if (!proud && (world.y < 1. || here.z > 0.)) {
		float lively = 1. - smoothstep(55., 95., distance(world, CAMERA_POSITION_WORLD));
		float drop = bed_drop(here);
		over = water_level(world.y, here, world.xz, lively) - world.y + drop;
		VERTEX.y -= drop;
		world.y -= drop;
	}
	if (proud) over = -stands;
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
	// Deep in the Blackspruce only needles.
	float gone = deep_in(world.xz).x;
	b = mix(b, vec4(0., 1., 0., 0.), gone);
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

// Rock is painted along the nearest eighth of a turn, and as a wall or as a ledge. On
// a bank a few metres high both change within one triangle and drew its edges, like
// folded paper. There the two paintings run into each other. High cliffs stay as they are.
vec4 low_face(float span) {
	float low = 1. - smoothstep(3.5, 5., world.y);
	if (low < .01) return cliff_face(grain, world, facing, span, .35);
	float eighths = atan(facing.z, facing.x) * 1.27324;
	float turn = floor(eighths);
	float next = smoothstep(.5 - .3 * low, .5 + .3 * low + .001, eighths - turn);
	float ledge = smoothstep(.74 - .16 * low, .74 + .16 * low + .001, facing.y);
	vec4 sum = vec4(0.);
	for (int i = 0; i < 4; i++) {
		float w = (i % 2 == 0 ? 1. - next : next) * (i < 2 ? 1. - ledge : ledge);
		if (w < .02) continue;
		float at = (turn + float(i % 2)) * .785398;
		float up = i < 2 ? min(facing.y, .73) : max(facing.y, .75);
		float out_ = sqrt(1. - up * up);
		sum += vec4(cliff_face(grain, world, vec3(cos(at) * out_, up, sin(at) * out_), span, .35).rgb, 1.) * w;
	}
	return vec4(sum.rgb / sum.a, .87);
}

// The colour of one kind, and in w how proud it stands where kinds meet.
vec4 surface(int k, vec2 field, vec2 dx, vec2 dy, float span, inout float pools) {
	float g = textureGrad(grain, field * .09, dx * .09, dy * .09).r;
	float fine = textureGrad(grain, field * .6, dx * .6, dy * .6).r;
	if (k == 4 || k == 6) {
		// The bed: rounded shingle, with sand lying over it in drifts.
		vec3 stone = textureGrad(shingle, field * .37, dx * .37, dy * .37).rgb;
		vec3 silt = mix(vec3(.34, .29, .20), vec3(.60, .52, .37), smoothstep(.25, .75, g)) * (.86 + .24 * fine);
		float drift = smoothstep(.40, .62, textureGrad(grain, field * .055, dx * .055, dy * .055).r + .25 * (.45 - stone.g));
		return vec4(mix(stone * vec3(1.18, 1.10, .92), silt, drift), .30);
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
		vec4 beach = vec4(sand.rgb * mix(vec3(.80, .77, .72), vec3(.66, .66, .64), coarse), .36 + .22 * sand.a);
		vec2 on = (field - stony_box.xy) * vec2(1., -1.) / stony_box.zw;
		float shingly = on == clamp(on, 0., 1.) ? smoothstep(.25, .6, texture(stony, on).r + (g - .5) * .5) : 0.;
		if (shingly > .01) {
			// A river's landing: pale grey stones, small ones washed in between.
			vec3 big = textureGrad(shingle, field * .19, dx * .19, dy * .19).rgb;
			vec3 small = textureGrad(shingle, field.yx * .47 + .4, dx.yx * .47, dy.yx * .47).rgb;
			vec3 stone = mix(small, big, smoothstep(.40, .56, g + (big.g - .4) * .5));
			float grey = dot(stone, vec3(.33));
			// Texture and light by themselves come out as snow.
			stone = mix(vec3(grey), stone, .5) * vec3(1.06, 1.08, 1.12) * (.78 + .95 * grey) * (.88 + .24 * fine);
			beach = mix(beach, vec4(stone, .36 + .4 * grey), shingly);
		}
		return beach;
	}
	return low_face(span);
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
	// So does the bed where a rock face lifts it out of the water.
	float face = share[4] * smoothstep(0., -.12, over) * smoothstep(.80, .66, facing.y);
	share[4] -= face;
	share[5] += face;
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
	vec2 deep = deep_in(world.xz);
	float sodden = 0.;
	if (deep.x > 0.) {
		// Old needles, no moss in the light, and rock that has been wet for years.
		float bright = dot(color, vec3(.35, .50, .15));
		vec3 dull = mix(vec3(bright) * vec3(1.16, .92, .74), vec3(bright) * vec3(.94, .97, .99), clamp(share[5] + deep.y, 0., 1.));
		// Needles have blown together in long drifts, and between them the soil shows.
		float drift = textureGrad(grain, field * vec2(.034, .061) + .2, dx * .034, dy * .061).r * .70 + textureGrad(grain, field * .13, dx * .13, dy * .13).r * .30;
		float piled = smoothstep(.40, .66, drift) * (1. - share[5]);
		dull *= mix(vec3(.74, .71, .72), vec3(1.26, 1.06, .84), piled);
		float close = textureGrad(grain, field * .9, dx * .9, dy * .9).r;
		float cushion = smoothstep(.54, .74, textureGrad(grain, field * .041 + .55, dx * .041, dy * .041).r + (close - .5) * .30) * (1. - deep.y) * (1. - share[5]);
		dull = mix(dull, vec3(.11, .135, .055) * (.55 + close), cushion * .60);
		// Hollows that never dry.
		sodden = smoothstep(.58, .70, textureGrad(grain, field * .038 + .83, dx * .038, dy * .038).r + (close - .5) * .06) * (1. - cushion) * (1. - share[5]) * deep.x;
		dull *= 1. - .55 * sodden;
		color = mix(color, dull * mix(.92, .62, share[5]), deep.x * .88);
		// Past the last living tree it is white in every season: rime, and threads.
		float rime = textureGrad(grain, field * .037 + .3, dx * .037, dy * .037).r * .6 + textureGrad(grain, field * .41, dx * .41, dy * .41).r * .5;
		color = mix(color, vec3(.60, .64, .65), smoothstep(.56, .84, rime + deep.y * .10 - share[1] * .12) * deep.y * .55);
	}
	float rough = mix(1., .34, sodden);
	float shine = mix(.2, .5, sodden);
	// Turf goes to straw by winter. What grows in the woods keeps its colour.
	float turf = share[0] * smoothstep(.02, .14, color.g - color.b) * year_state.z;
	color = mix(color, vec3(dot(color, vec3(.40, .52, .08))) * vec3(1.30, 1.06, .62), turf * .62);
	float hollow = textureGrad(grain, field * .043 + .11, dx * .043, dy * .043).r;
	// Neither comes under a roof, bar a little blown in at the edge.
	float sky = roof_count > 0 && max(lying, year_state.w) > .01 ? 1. - roofed(world + vec3(hollow - .5, 0., .5 - hollow) * .9, .16) : 1.;
	float snow = lying * sky;
	// Rain darkens the ground and stands in its hollows.
	float soak = sky * year_state.w * (1. - water) * smoothstep(.45, .8, facing.y);
	if (soak > .01) {
		// Puddles in the tracks above all, some between the setts, few on turf.
		float deep = puddle_bed(world.xz) + fray.x * .035 + clamp((.20 - dot(color, vec3(.33))) * .25, -.03, .03);
		float edge = puddle_edge(year_state.w) + .035 * share[2] + .12 * share[0] + share[3] + share[5];
		float flat_ = smoothstep(.972, .988, facing.y) * sky * (1. - smoothstep(.02, .2, water)) * step(snow, .5);
		float mud = smoothstep(edge - .075, edge, deep) * flat_;
		float puddle = smoothstep(edge, edge + .016, deep) * flat_;
		color *= mix(1., .76, soak) * mix(1., .70, mud);
		rough = mix(rough, .62, soak);
		shine = mix(shine, .32, soak);
		float struck = sky_state.y > .02 && span < .05 ? drips(world.xz, sky_state.y) : 0.;
		EMISSION = air_dim * struck * .10 * soak * dim;
		if (puddle > .01) {
			// Brown water with the sky in it.
			vec3 from = normalize(world - CAMERA_POSITION_WORLD);
			vec3 up = leaning(wave_slopes(world.xz, vec2(0., .05 + .22 * sky_state.y), span));
			// Far more of it than real water would show from so high up, or it
			// looks like tar.
			float sent = .36 + .5 * mirror(up, from, 0.);
			vec3 sky_ = pow(clamp(mirrored_sky(reflect(from, up), 2.), vec3(0.), vec3(.80)), vec3(2.2));
			sky_ = mix(vec3(dot(sky_, vec3(.3, .6, .1))), sky_, .62) * vec3(1.06, 1., .90);
			float down = clamp((deep - edge) * 9., 0., 1.);
			color = mix(color, mix(color * .85, vec3(.19, .140, .085), down * .75) * (1. - sent * .6), puddle);
			EMISSION = mix(EMISSION, (sky_ * sent * 1.15 + air_dim * struck * .30) * dim, puddle);
			rough = mix(rough, .16, puddle);
			shine = mix(shine, .5, puddle);
		}
	}
	pools *= share[0];
	if (pools > .01) {
		color *= 1. - .35 * pools;
		rough = mix(1., .52, pools);
		shine = mix(.2, .34, pools);
		vec3 from = normalize(world - CAMERA_POSITION_WORLD);
		EMISSION = air_haze * pools * .10 * (1. + 3. * pow(1. - abs(from.y), 4.)) * dim;
	}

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
	if (snow > .05 && water < .98) {
		// Trodden thin and dirty along the roads (motion.gd TRODDEN).
		float road = share[1] + share[2];
		float fine = textureGrad(grain, field * .47, dx * .47, dy * .47).r;
		// Long low drifts, lit from one side, and a little sparkle of grit.
		vec2 swept = field * vec2(.021, .049);
		float drifted = textureGrad(grain, swept + vec2(.022, -.030), dx * .049, dy * .049).r - textureGrad(grain, swept, dx * .049, dy * .049).r;
		float deep = snow * mix(1., .4, road);
		float rest = clamp(.55 * fine + .75 * hollow - .15 + road * .22 * smoothstep(.4, .6, wander.x + .5), 0., 1.);
		float cover = snow_cover(deep, rest, facing.y) * smoothstep(.30, .05, water);
		vec3 white = snow_color(clamp(.74 + .14 * smoothstep(.35, .65, hollow) + clamp(drifted * .9, -.22, .14) + (fine - .5) * .12, 0., 1.));
		white *= mix(vec3(1.), vec3(.80, .77, .74), road * .55);
		color = mix(color, white, cover);
		rough = mix(rough, .85, cover);
		shine = mix(shine, .25, cover);
		EMISSION *= 1. - cover;
	}
	ALBEDO = color * dim * light;
	ROUGHNESS = rough;
	SPECULAR = shine;
	TONE_PAINTED
	TONE_SHONE
}
