shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
// What somebody sees who is only a light (wisp_view.gd). Drawn over the whole
// view: the land close by is a shape in the mist, further off there is nothing,
// and where its owner has never walked it stands like a bank. Warm things,
// people and fires and lit windows, come through it.
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D known : repeat_disable, filter_linear;  // metres into known land, 0 to 1
uniform vec4 box;            // its west, its south (as z) and how wide it is
uniform vec3 at;             // the light, or after it the body
uniform vec3 thin : source_color = vec3(.30, .38, .52);
uniform vec3 thick : source_color = vec3(.44, .52, .64);
uniform vec3 fire : source_color = vec3(1., .62, .30);
uniform float amount : hint_range(0., 1.) = 0.;
uniform float opened = 0.;   // metres round the body that have cleared again
uniform float dense = 0.;    // 1: earth over everything, not mist
uniform float gold : hint_range(0., 1.) = 0.;
uniform vec4 warm[24];       // where, and how much
uniform int warms = 0;
uniform vec4 calling[8];     // a settlement: east, north, how bright
uniform int calls = 0;
uniform vec3 hearth : source_color = vec3(1., .66, .36);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1., 1.);
}

float hash(vec2 p) {
	p = fract(p * vec2(.1031, .1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(hash(i), hash(i + vec2(1., 0.)), f.x), mix(hash(i + vec2(0., 1.)), hash(i + vec2(1., 1.)), f.x), f.y);
}

void fragment() {
	float depth = texture(depth_map, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, depth) * 2. - 1.;
#else
	vec3 ndc = vec3(SCREEN_UV * 2. - 1., depth);
#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.);
	vec3 there = (INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.)).xyz;
	// The sky and the far land are as far off as anything gets.
	vec2 off = clamp(there.xz - at.xz, vec2(-200.), vec2(200.));
	vec2 p = at.xz + off;
	float away = length(off);
	float wave = noise(p * .16 + vec2(TIME * .10, -TIME * .07)) * .65 + noise(p * .43 - vec2(TIME * .13, TIME * .05)) * .35;
	float veil = mix(.63, .97, smoothstep(2., 24., away + (wave - .5) * 11.));
	vec2 uv = vec2(p.x - box.x, box.y - p.y) / box.z;
	float mine = texture(known, uv).r;
	float bank = 1. - smoothstep(.0, .85, mine + (wave - .5) * .5 * step(.001, mine));
	// Where nothing was drawn to tell how far off it is, there is nothing.
	bank = max(bank, smoothstep(55., 80., away));
	veil = max(veil, bank * .997);
	veil = max(veil, dense);
	vec3 mist = mix(thin, thick, clamp(wave * .55 + bank * .65, 0., 1.));
	float glow = 0.;
	float shows = 0.;
	for (int i = 0; i < warms; i++) {
		vec3 d = there - warm[i].xyz;
		float r = dot(d, d);
		glow += warm[i].w * (.55 * exp(-r / 2.2) + .30 * exp(-r / 26.));
		shows += warm[i].w * exp(-r / 1.9);
	}
	// Something warm in ground its owner never walked is not told of, but a lit
	// window may be: it stays behind the bank.
	glow = min(glow, 1.) * (1. - bank);
	veil *= 1. - .80 * min(shows, 1.) * (1. - bank);
	mist = mix(mist, fire, glow * .80);
	float far_glow = 0.;
	for (int i = 0; i < calls; i++) {
		vec2 c = vec2(calling[i].x, -calling[i].y) - at.xz;
		vec2 line = normalize(c);
		// Long towards the place and narrow across, as a light at the end of a lane.
		vec2 d = vec2(dot(off - c, line), dot(off - c, vec2(-line.y, line.x)));
		far_glow += calling[i].z * exp(-(max(d.x, 0.) * max(d.x, 0.) / 160. + min(d.x, 0.) * min(d.x, 0.) / 60. + d.y * d.y / 34.)) * (.75 + .5 * wave);
	}
	far_glow = min(far_glow, 1.);
	mist = mix(mist, hearth, far_glow * .62);
	veil = max(veil, far_glow * .80);
	// Home again: warmth goes out from the body and the mist with it.
	float rim = opened > 0. && dense < .5 ? exp(-pow((away - opened) / 9., 2.)) : 0.;
	veil *= opened > 0. ? smoothstep(opened - 9., opened + 8., away) : 1.;
	ALBEDO = mix(mist, vec3(1., .74, .36), max(rim * .85, gold * exp(-away / 9.)));
	ALPHA = clamp(max(veil * amount, max(rim * .30 * gold, gold * (.12 + .62 * exp(-away / 5.))) * amount), 0., 1.);
}
