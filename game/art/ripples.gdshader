shader_type canvas_item;
render_mode unshaded, blend_disabled;
// A tank of real ripples round the traveller (0.54, ripples.gd): the wave
// equation on a grid. Each step a point's height carries on as it was going,
// pulled toward the height of its neighbours. Rings spread, cross, and come
// back off the bank.
//
// Heights need more than eight bits, so each takes two channels: red and green
// the height now, blue and alpha the height a step ago.
uniform sampler2D before : filter_nearest, repeat_disable;
uniform sampler2D water_map : filter_linear, repeat_disable;
uniform sampler2D water_far : filter_linear, repeat_disable; // past the edges of water_map
uniform vec4 area;             // west and north corner in metres, metres across
uniform vec2 moved = vec2(0.); // how many cells the tank moved since the last step
uniform vec4 drops[16];        // place in the tank (0 to 1), radius in cells, push
uniform float cells = 256.;
uniform float tide_out = 6.5;  // how far in the tide has brought the shore
uniform float pull = .013;     // the ripples' pace, squared, in cells a step
uniform bool showing = false;  // the last picture: slopes and froth, for the surface

float open_(vec2 two) {
	return (floor(two.x * 255. + .5) * 256. + floor(two.y * 255. + .5)) / 65535. - .5;
}

vec2 shut(float h) {
	float v = clamp(h + .5, 0., 1.) * 65535.;
	float high = floor(v / 256.);
	return vec2(high, floor(v - high * 256. + .5)) / 255.;
}

vec4 cell(vec2 at) {
	if (any(lessThan(at, vec2(0.))) || any(greaterThanEqual(at, vec2(cells)))) return vec4(128. / 255., 0., 128. / 255., 0.);
	vec4 was = texelFetch(before, ivec2(at), 0);
	// Nothing drawn here yet is still water, not a hole half a metre deep.
	return was.r + was.g == 0. ? vec4(128. / 255., 0., 128. / 255., 0.) : was;
}

bool dry(vec2 at) {
	vec2 p = area.xy + at / cells * area.z;
	vec2 uv = vec2((p.x - 384.) / 2112., 1. - (-p.y - 1728.) / 4800.);
	vec2 rim = min(uv, 1. - uv) * vec2(2112., 4800.);
	vec4 m = (min(rim.x, rim.y) > 12. ? textureLod(water_map, uv, 0.) : textureLod(water_far, vec2(p.x / 7680., 1. + p.y / 10752.), 0.)) * 255.;
	return m.b * .25 - 16. + (m.a > 140. ? tide_out : 0.) < .1;
}

void fragment() {
	vec2 at = floor(UV * cells) + moved;
	vec4 here = cell(at);
	float h = open_(here.rg);
	if (showing) {
		vec2 lean = vec2(open_(cell(at + vec2(1., 0.)).rg) - open_(cell(at - vec2(1., 0.)).rg),
			open_(cell(at + vec2(0., 1.)).rg) - open_(cell(at - vec2(0., 1.)).rg));
		COLOR = vec4(clamp(lean * 3.2 + .5, 0., 1.), clamp((abs(h) - .05) * 7., 0., 1.), 1.);
	} else {
		float last = open_(here.ba);
		float round_ = 0.;
		for (int i = 0; i < 4; i++) {
			vec2 next = at + vec2(i == 0 ? 1. : i == 1 ? -1. : 0., i == 2 ? 1. : i == 3 ? -1. : 0.);
			// A bank sends ripples back.
			round_ += dry(next - moved) ? h : open_(cell(next).rg);
		}
		float next = h + (h - last) * .994 + (round_ - 4. * h) * pull;
		next *= .9965;
		// Let them out quietly at the tank's edges.
		vec2 rim = min(UV, 1. - UV);
		next *= smoothstep(.0, .07, min(rim.x, rim.y));
		for (int i = 0; i < 16; i++) {
			if (drops[i].w == 0.) continue;
			float r = length(UV - drops[i].xy) * cells / drops[i].z;
			// Pushed down in the middle and up around it, so no water is lost.
			if (r < 2.6) next -= drops[i].w * (1. - r * r) * exp(-r * r);
		}
		if (abs(next) < .00002) next = 0.;
		COLOR = vec4(shut(next), here.rg);
	}
}
