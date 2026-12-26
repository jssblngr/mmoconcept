shader_type spatial;
render_mode ambient_light_disabled;
#include "res://art/tone.gdshaderinc"
// The inside of the Redjaw Hive (0.49, world/hollow.gd): clay that a thousand
// small jaws have worked, trodden floors that crack as they dry, and the raw
// cut of the earth above. COLOR is what glows on it, worked out once, and
// CUSTOM0 which way that is, so it picks out every lump; COLOR.a is how near
// it is to black. UV.x: 0 floor, 1 wall, 2 cut top; UV.y: metres up the wall
// or to the top, or how near a wall the floor is. UV2: fungus, then wax
// (above 0) or water. The three pictures are scans: red and green lean, blue
// shade, alpha height (tools/hive_art.py surfaces).
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D trodden : repeat_enable, filter_linear_mipmap;
uniform sampler2D rubble : repeat_enable, filter_linear_mipmap;
uniform sampler2D chewed : repeat_enable, filter_linear_mipmap;
uniform vec3 clay_here = vec3(.66, .40, .24);
uniform vec3 dark_here = vec3(.29, .16, .10);
uniform vec3 about_here = vec3(.3); // what light there is everywhere
uniform float embers = 0.; // resin that still smoulders down in the cracks
#ifdef DOORWAY
#include "res://art/doorway.gdshaderinc"
#endif
varying vec3 world;
varying vec3 facing;
varying vec3 whence;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	whence = CUSTOM0.xyz;
}

// How far a place is from the rim of its cell of comb, and which cell.
vec3 cell(vec2 p) {
	const vec2 s = vec2(1., 1.7320508);
	vec4 c = floor(vec4(p, p - vec2(.5, 1.)) / s.xyxy) + .5;
	vec4 h = vec4(p - c.xy * s, p - (c.zw + .5) * s);
	vec4 o = dot(h.xy, h.xy) < dot(h.zw, h.zw) ? vec4(h.xy, c.xy) : vec4(h.zw, c.zw + 9.);
	vec2 q = abs(o.xy);
	return vec3(.5 - max(dot(q, s * .5), q.x), o.zw);
}

void fragment() {
	vec3 at = vec3(world.x - 12288., world.y, world.z);
	float seen = COLOR.a;
	vec3 clay = clay_here;
	vec3 dark = dark_here;
	vec3 about = about_here;
#ifdef DOORWAY
	float there = through_door(world);
	if (there <= 0.) {
		discard;
	}
	seen *= there;
	at += moved;
	float share = mingled(world);
	clay = mix(clay, meets_clay, share);
	dark = mix(dark, meets_dark, share);
	about = mix(about, meets_about, share);
#endif
	vec3 flat_out = normalize(facing);
	vec3 n = flat_out;
	vec3 tone;
	vec3 own_light = vec3(0.);
	float open = 1.;
	float gloss = 0.;
	float broad = texture(grain, at.xz * .023).r;
	float wide = texture(grain, at.zx * .0083 + .3).r;
	ROUGHNESS = .95;
	SPECULAR = .12;
	if (UV.x < .5) {
		float near = UV.y;
		float fine = texture(grain, at.xz * .17 + 3.).r;
		float grit = texture(grain, at.xz * .57 + 7.).r;
		// Two lays of the same cracked mud, turned, so that neither repeats.
		vec4 a = texture(trodden, at.xz * .135);
		vec4 b = texture(trodden, mat2(vec2(.8, .6), vec2(-.6, .8)) * at.xz * .105 + .4);
		b.rg = (b.rg - .5) * mat2(vec2(.8, .6), vec2(-.6, .8)) + .5;
		vec4 mud = mix(a, b, smoothstep(.40, .60, broad * .7 + fine * .3));
		vec4 lumps = texture(rubble, at.xz * .42);
		// Crumbs and clods where nobody walks, trodden smooth where they do.
		float loose = smoothstep(.34, .74, near * (1. + .9 * (fine - .5) + .7 * (lumps.a - mud.a)));
		vec4 lay = mix(mud, lumps, loose);
		// It has dried and cracked in places and is worn smooth in others.
		float dry = smoothstep(.36, .60, wide * .35 + broad * .45 + fine * .20);
		vec4 dust = texture(rubble, at.zx * .21 + .6);
		vec2 lean = mix(mix(dust.rg - .5, (mud.rg - .5) * 1.5, dry), (lumps.rg - .5) * 1.8, loose);
		float crack = (1. - smoothstep(.22, .42, mud.b)) * mix(.25, 1., dry);
		tone = mix(dark * 1.4, clay, clamp(.30 + .75 * (broad - .5) + .9 * wide * wide + .40 * (fine - .5), 0., 1.));
		tone *= mix(.80 + .40 * mix(dust.b, mud.b, dry), .45 + 1.1 * lumps.b, loose) * (.88 + .24 * grit);
		tone *= 1. - .42 * crack * (1. - loose);
		tone = mix(tone, dark * (.55 + 1.2 * lay.b), .58 * loose);
		// Damp: darker, and it takes the light.
		float damp = smoothstep(.49, .68, wide * .7 + broad * .3 + .04 * (.5 - lay.a)) * (1. - .7 * loose);
		tone *= mix(vec3(1.), vec3(.68, .62, .58), damp);
		gloss = .55 * damp;
		own_light += vec3(1., .20, .06) * embers * crack * (1. - loose) * smoothstep(.55, .75, broad + .3 * fine - .1) * .16;

		// Mould: a soft bed with threads of light run through it.
		float fungus = clamp(UV2.x, 0., 1.) * smoothstep(.34, .54, wide * .35 + broad * .40 + fine * .25 + .12 * (lay.a - .5));
		vec3 bed = mix(vec3(.19, .27, .21), vec3(.33, .43, .31), smoothstep(.30, .72, fine * .55 + broad * .25 + lumps.a * .20)) * (.74 + .50 * lumps.b);
		tone = mix(tone, bed, fungus);
		lean = mix(lean, (lumps.rg - .5) * .9, fungus);
		float thread = smoothstep(.030, .0, abs(texture(grain, at.xz * .11 + 21.).r - .5)) + .6 * smoothstep(.035, .0, abs(texture(grain, at.zx * .19 + 31.).r - .5));
		own_light += vec3(.18, .72, .60) * fungus * thread * .17 * (.75 + .25 * sin(TIME * .7 + broad * 40.));
		gloss *= 1. - fungus;

		// Comb laid underfoot: cells filled and trodden flat, some still sweet.
		float wax = clamp(UV2.y, 0., 1.) * smoothstep(.500, .560, (1. - wide) * .45 + broad * .40 + fine * .15 + .10 * (lay.a - .6) + .28 * near * near);
		if (wax > 0.) {
			vec3 hex = cell(at.xz * 1.65 + .14 * (fine - .5));
			float own = fract(sin(dot(hex.yz, vec2(127.1, 311.7))) * 43758.5453);
			float rim = smoothstep(.12, .06, hex.x);
			float sweet = step(1.18, own + .75 * smoothstep(.46, .64, texture(grain, at.xz * .09 + 41.).r)) * smoothstep(.08, .16, hex.x);
			vec3 comb = mix(vec3(.50, .285, .125), vec3(.60, .36, .16), own) * (.66 + .6 * lay.b) * mix(.70, 1., smoothstep(.09, .22, hex.x));
			comb = mix(comb, vec3(.74, .49, .235) * (.62 + .6 * lay.b), rim);
			comb = mix(comb, vec3(.62, .27, .035), sweet);
			tone = mix(tone, comb, wax);
			lean = mix(lean, (lay.rg - .5) * .6, wax);
			gloss = mix(gloss, .35 + .6 * sweet, wax);
			own_light += vec3(1., .50, .11) * sweet * wax * .13;
		}
		n = normalize(vec3(lean.x, 1. - .55 * dot(lean, lean), -lean.y));
		open = (1. - .60 * smoothstep(.55, 1., near)) * (.72 + .28 * smoothstep(.05, .30, lay.a));

		float wet = clamp(-UV2.y, 0., 1.);
		if (wet > 0.) {
			// Still water, black but for a rim where it takes the light.
			vec2 w = at.xz * .35;
			vec2 ripple = vec2(texture(grain, w + TIME * vec2(.011, .007)).r - texture(grain, w * 1.3 - TIME * vec2(.008, .012) + .5).r,
				texture(grain, w * 1.1 + TIME * vec2(-.009, .010) + .3).r - texture(grain, w * .9 + TIME * vec2(.012, -.006) + .8).r);
			float edge = smoothstep(.15, .95, wet + .35 * (lay.a - .5));
			vec3 deep = mix(vec3(.14, .52, .50), vec3(.020, .15, .18), smoothstep(.45, 1., wet));
			tone = mix(tone * mix(1., .45, smoothstep(0., .4, wet)), deep * (.7 + .6 * broad), edge);
			n = normalize(mix(n, normalize(vec3(ripple.x * .9, 1., ripple.y * .9)), edge));
			gloss = mix(max(gloss, .6 * smoothstep(0., .3, wet)), 1.35, edge);
			open = mix(open, 1., edge);
			own_light += mix(vec3(.08, .46, .44) * .22, vec3(.006, .060, .072), smoothstep(.4, 1., wet)) * edge * (.7 + .6 * broad + 1.2 * (ripple.x + ripple.y));
		}
		ROUGHNESS = mix(.95, .16, clamp(gloss, 0., 1.));
		SPECULAR = .12 + .4 * clamp(gloss, 0., 1.);
	} else if (UV.x < 1.5) {
		// The clay from its two sides, near and broad.
		float up = UV.y;
		vec2 side = pow(abs(flat_out.xz), vec2(3.));
		side /= side.x + side.y;
		vec4 a = texture(chewed, vec2(at.z, -at.y) * .50) * side.x + texture(chewed, vec2(at.x, -at.y) * .50) * side.y;
		vec4 b = texture(chewed, vec2(at.z, -at.y * 1.5) * .155 + .3) * side.x + texture(chewed, vec2(at.x, -at.y * 1.5) * .155 + .3) * side.y;
		vec2 lean = (a.rg - .5) * .95 + (b.rg - .5) * 1.7;
		vec3 along = normalize(vec3(flat_out.z, 0., -flat_out.x) + vec3(0., 0., 1e-4));
		n = normalize(flat_out + along * lean.x + vec3(0., 1., 0.) * lean.y);
		// Beds of older and newer earth, sagging as they go.
		float sag = texture(grain, at.xz * .035).r * 2.2 + texture(grain, at.xz * .16).r * .35;
		float bedding = texture(grain, vec2((at.y + sag) * .43, .37)).r;
		float seam = smoothstep(.10, .0, abs(fract((at.y + sag) * .62) - .5) - .02);
		tone = mix(dark * 1.25, clay, clamp(.10 + .85 * bedding + .35 * (b.b - .5), 0., 1.));
		tone = mix(tone, dark * 1.05, .45 * seam);
		tone *= (.62 + .95 * a.b) * (.72 + .72 * b.b);
		open = (.58 + .42 * smoothstep(.10, .50, b.a)) * (.66 + .34 * smoothstep(.08, .42, a.a));
		open *= mix(.50, 1., smoothstep(-.1, .75, up));
		float splash = smoothstep(1.7, .1, up + 1.1 * (b.a - .5));
		tone = mix(tone, vec3(.70, .42, .15) * (.45 + a.b), clamp(UV2.y, 0., 1.) * .75 * splash);
		tone = mix(tone, vec3(.13, .26, .19) * (.4 + 1.2 * a.b), clamp(UV2.x, 0., 1.) * .8 * splash);
		gloss = max(clamp(UV2.y, 0., 1.) * .5 * splash, clamp(-UV2.y, 0., 1.) * splash);
		// It goes up into the dark.
		float rise = smoothstep(1.8, 4.1, up);
		tone *= 1. - .55 * rise;
		ROUGHNESS = mix(.95, .4, gloss);
	} else {
		// Raw earth where it is cut away: a broken rim, and then nothing.
		float steep = smoothstep(.75, .45, flat_out.y);
		vec4 a = mix(texture(rubble, at.xz * .42), texture(rubble, abs(flat_out.x) > abs(flat_out.z) ? at.zy * .42 : at.xy * .42), steep);
		vec2 lean = (a.rg - .5) * 1.5;
		n = normalize(flat_out + vec3(lean.x, 0., -lean.y) * (1. - .5 * steep));
		float rim = smoothstep(.55, 1., COLOR.a + .35 * (a.a - .5));
		tone = mix(dark * .5, mix(dark, clay, .55), rim) * (.45 + 1.1 * a.b);
		tone *= 1. - .62 * smoothstep(1.2, 3.8, UV.y);
	}
	ALBEDO = tone * seen * (.45 + .55 * open);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);

	// What glows on it, brighter on the side of a lump that looks that way.
	float sure = clamp(length(whence), 0., 1.);
	vec3 way = whence / max(sure, 1e-3);
	float straight = max(dot(flat_out, way), 0.) + .42;
	float faced = max(dot(n, way) + .42, 0.) / straight;
	float glowing = mix(1., clamp(faced, 0., 2.4), sure * .92);
	float takes = UV.x > 1.5 ? .8 : UV.x > .5 ? 1.15 : 1.;
	vec3 lit = COLOR.rgb * glowing * takes * mix(open, 1., .25);
	// The rest of the light has no side, but the three views all look north,
	// and a little more falls from above than comes up from below.
	float hang = UV.x > .5 && UV.x < 1.5 ? .50 + .28 * max(n.z, 0.) + .34 * n.y : .30 + .70 * n.y;
	lit += about * max(hang, .08) * open;
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world);
	float glint = pow(max(dot(n, normalize(way + eye)), 0.), 38.) * sure * gloss;
	EMISSION = (tone * lit + own_light + COLOR.rgb * glint * .55) * seen;
	TONE_PAINTED
	TONE_SHONE
}

void light() {
	if (!LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.) * ATTENUATION * LIGHT_COLOR / PI;
		float shine = clamp(1. - ROUGHNESS, 0., 1.);
		SPECULAR_LIGHT += pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.), 46.) * shine * shine * .25 * ATTENUATION * LIGHT_COLOR;
	}
}
