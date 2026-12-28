shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_always, cull_disabled, shadows_disabled;
#include "res://art/tone.gdshaderinc"
// The water's surface (0.54), a clear skin over the bed that ground.gdshader
// draws. It adds only what a surface has: the sky it mirrors, sparks of the
// sun, foam, and light through the top of a breaking wave. What is seen
// through it (sand, piles, fish) is drawn beneath and has already lost its
// light to the depth, so nothing here has to copy the screen, which the M1
// Air would pay for dearly.
//
// One mesh and one material for all water. Vertex colour: red how much of the
// place is painted as water, green how much is cliff.
uniform vec4 lamps[4];        // fires and lanterns near the water: place, strength
uniform vec4 lamp_looks[4];   // their colours
uniform sampler2D wake : filter_linear, repeat_disable; // ripples.gd
uniform vec4 wake_area;       // west and north corner, metres across, 1 if there is one
varying vec3 world;
#include "res://art/water.gdshaderinc"
#include "res://art/weather.gdshaderinc"
#include "res://art/mist.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	vec4 here = trusting(water_at(world.xz), COLOR.r, COLOR.g);
	float lively = 1. - smoothstep(55., 95., distance(world, CAMERA_POSITION_WORLD));
	float lift = water_level(world.y, here, world.xz, lively) - world.y + .015;
	VERTEX.y += lift;
	world.y += lift;
}

// Slopes drawn along by the current. Two copies take turns, each starting over
// while the other is seen, so the river flows without end. The ripples are
// read at three places down the stream, which draws them out into the long
// smooth strands that fast water has.
vec2 river_slopes(vec2 p, vec2 flow, float quick, float span, out float strand) {
	vec2 along = flow / max(length(flow), .05);
	float offset = textureLod(foam, p * .004, 3.).a * 1.7;
	vec2 total = vec2(0.);
	strand = 0.;
	float fine = 1. - smoothstep(.05, .30, span);
	for (int k = 0; k < 2; k++) {
		float turn = fract(sea_state.x / 1.4 + offset + float(k) * .5);
		vec2 at = p - flow * (turn - .5) * 1.4 + float(k) * vec2(7.3, 3.1);
		vec2 step_ = along * mix(.16, .42, quick);
		float weight = 1. - abs(2. * turn - 1.);
		vec2 broad = texture(waves, at / 9.).ba - .5;
		vec2 lean = vec2(0.);
		for (int i = -1; i <= 1; i++) lean += texture(waves, (at + step_ * float(i)) / SHORT_TILE).ba - .5;
		total += (broad * .9 + lean * .5 * fine) * weight;
		strand += (texture(foam, at * .10 + step_ * .10).r + texture(foam, at * .10 - step_ * .10).r + texture(foam, at * .10 + step_ * .3).r + texture(foam, at * .10 - step_ * .3).r) * .25 * weight;
	}
	return total;
}

void fragment() {
	vec2 p = world.xz;
	vec4 here = trusting(water_at(p), COLOR.r, COLOR.g);
	float open = max(here.w, 0.);
	float tide = tidal(here.w);
	float still = here.z + FLOOD * sea_state.y * tide;
	vec2 torn = vec2(texture(foam, p * .061).a, texture(foam, p * .17 + .3).b);
	float edge = water_edge(still, p, open, torn);
	float wet = smoothstep(0., .16, edge);
	if (wet < .004) discard;

	float span = max(length(dFdx(p)), length(dFdy(p)));
	float away = distance(world, CAMERA_POSITION_WORLD);
	vec3 from = (world - CAMERA_POSITION_WORLD) / away;
	float speed = length(here.xy);
	float river = smoothstep(.12, .5, speed);
	float deep = smoothstep(.1, 7., still);
	float height = sea_height(still, p, open);
	float cover = 0.;
	float web = 0.;
	float strand = 0.;

	// How the surface lies: the wind's waves, higher where the coast is open,
	// or the current's.
	float rough = mix(.30, 1., smoothstep(.0, .55, open)) * sea_state.z;
	vec2 slope = vec2(0.);
	if (river < .999) slope = wave_slopes(p, vec2(.75, .62) * rough * mix(.25, 1., deep), span) * (1. - river);
	if (river > 0.) {
		float quick = smoothstep(1., 3.4, speed);
		slope += river_slopes(p, here.xy, quick, span, strand) * mix(.35, .95, quick) * river * mix(.3, 1., deep);
		float torrent = clamp(-here.w * 1.10 + quick * .16, 0., 1.);
		cover = torrent * river * .62;
		web = strand;
	}
	// The surf's own shape: up its front, down its back.
	if (open > .01) {
		vec2 out_ = vec2(water_at(p + vec2(3., 0.)).z - water_at(p - vec2(3., 0.)).z,
			water_at(p + vec2(0., 3.)).z - water_at(p - vec2(0., 3.)).z) / 6.;
		slope += clamp(out_ * (sea_height(still + .4, p, open) - height) * 1.6, vec2(-.6), vec2(.6));
		// Foam rides in and is drawn back with each wave.
		vec2 ride = p + out_ * surf_shape(surf_phase(still, p)) * .7;
		web = max(web, texture(foam, ride * .082).r * .72 + texture(foam, ride * .21 + .3).r * .28);
		cover = max(cover, surf_foam(still, p, open));
	}
	if (wake_area.w > .5) {
		// Rings and wakes from whatever moves in the water.
		vec2 at = (p - wake_area.xy) / wake_area.z;
		if (all(greaterThan(at, vec2(.01))) && all(lessThan(at, vec2(.99)))) {
			vec4 w = texture(wake, at);
			slope += (w.rg - .5) * 2.4 * (1. - smoothstep(.05, .30, span));
			cover = max(cover, w.b * .55);
			web = max(web, texture(foam, p * .16).r * step(.01, w.b));
		}
	}
	// The lip of each tongue as it slides up the sand, or a pond laps.
	float froth = mix(texture(foam, p * .19).g, .5, smoothstep(.012, .04, span));
	float lace = texture(foam, p * .23 + torn * .06).r;
	float lip = smoothstep(.0, .10, edge) * smoothstep(mix(.30, .85, min(open * 3., 1.)), .08, edge);

	vec3 up = leaning(slope);
	// Mirrored things keep their shape better than the ripples would let them.
	float calm = mix(.26, .13, smoothstep(.0, .25, open));
	calm *= mix(1., .45, river);
	vec3 to = reflect(from, leaning(slope * calm));
	float sky = mirror(leaning(slope * .8), from, max(river, smoothstep(.0, .3, open))) * mix(.35, 1., smoothstep(.0, 1.6, still));
	vec3 light = mirrored_sky_and_moon(to, reflect(from, leaning(slope * calm * mix(2.1, 1.35, river))), 1.) * sky + glitter(slope, from) + sea_road(slope, from, span);
	for (int i = 0; i < 4; i++) {
		if (lamps[i].w < .01) continue;
		vec3 at = lamps[i].xyz - world;
		float d = length(at);
		// Broken into flakes by the ripples, and never a hard white spot.
		vec3 r = reflect(from, leaning(slope * 1.7));
		float shines = lamps[i].w * pow(max(dot(r, at / d), 0.), 60.) / (1. + d * d * .02);
		light += lamp_looks[i].rgb * shines * .62 / (1. + shines * .55);
	}
	float solid = sky;

	// Light comes through the top of a wave about to break.
	float glow = smoothstep(.08, .42, height) * .5;
	light = light + GREEN * 1.5 * daylit(vec3(0., 1., 0.)) * glow * (1. - solid);
	solid += glow * .55 * (1. - solid);

	// Foam: threads first, filling in to thick white with its own soft relief.
	float white = smoothstep(1.0 - cover, 1.22 - cover * .85, web) * smoothstep(0., .06, cover);
	// Too far off to see the threads, there is only so much white.
	white = mix(white, cover * .9, smoothstep(.04, .16, span));
	white = max(white * .94, lip * smoothstep(.22, .58, mix(lace, .5, smoothstep(.04, .16, span)) + lip * .16) * mix(.34, .90, min(open * 4., 1.)));
	vec3 lather = mix(vec3(.40, .56, .57), vec3(.74, .78, .77), smoothstep(.25, 1.05, white * .42 + froth * .22 + torn.y * .5));
	light = mix(light, lather * daylit(leaning(slope * .5)), white);
	solid = mix(solid, 1., white);

	// Far off, the skin closes over and becomes the sea vista.gd draws.
	float far = smoothstep(60., 125., away);
	if (far > 0.) {
		vec3 sea = mix(deep_sea(p, from, span, rough), lather * daylit(vec3(0., 1., 0.)), white);
		light = mix(light, sea, far);
		solid = mix(solid, 1., far);
	}
	// Rain rings, near enough to be seen.
	if (sky_state.y > .02 && span < .05) light += air_dim * drips(p, sky_state.y) * .22;
	// The shadow of a cloud dulls what the water shows as well.
	light *= mix(1., cloud_light(p), .55);
	// Ice, on water that neither runs nor feels the tide (0.59).
	if (ice_high.w > .5 && tide <= 0. && river < .5) {
		float c = coldness(world.z, world.y);
		float ice = by_cold(ice_low, ice_high, c);
		float over = ice_over(ice, still, torn.x * .6 + torn.y * .4) * (1. - smoothstep(.0, .5, river));
		if (over > .01) {
			float bears = smoothstep(21., 25., ice);
			// Grey and glassy, whiter with age, with long cracks through it.
			float cloudy = texture(foam, p * .031).a * .6 + texture(foam, p * .11 + .2).b * .4;
			float seam = abs(texture(foam, p * .017 + .1).a - .5) + abs(texture(foam, p * .052).b - .5) * .35;
			float crack = smoothstep(.030, .004, seam) * (1. - smoothstep(.05, .25, span));
			vec3 floor_ = mix(vec3(.17, .29, .35), vec3(.47, .57, .63), clamp(cloudy * .75 + bears * .22, 0., 1.));
			floor_ = mix(floor_, vec3(.74, .80, .84), crack * .75);
			float drift = by_cold(drift_low, drift_high, c);
			floor_ = mix(floor_, snow_color(.6 + .5 * (torn.x - .4)), snow_cover(drift * 1.3, cloudy, 1.));
			vec3 seen = floor_ * daylit(vec3(0., 1., 0.)) * cloud_light(p);
			seen += mirrored_sky(reflect(from, vec3(0., 1., 0.)), 2.) * mirror(vec3(0., 1., 0.), from, .6) * .55 * (1. - snow_cover(drift * 1.3, cloudy, 1.));
			light = mix(light, seen, over);
			solid = mix(solid, mix(.80, 1., bears), over);
			wet = max(wet, over);
		}
	}
	ALBEDO = light * wet;
	ALPHA = clamp(solid * wet, 0., 1.);
	FOG = misted(VERTEX, ALPHA);
	TONE_MELTED
}
