shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// What a fish or a float does to the surface (making/fishing_view.gd), one
// flat square each. INSTANCE_CUSTOM: x which mark, y its age or strength 0 to
// 1, z a number of its own, w the fish's shape.
varying flat vec4 mark;
varying flat vec4 paint;

void vertex() {
	mark = INSTANCE_CUSTOM;
	paint = COLOR;
}

float body(vec2 p, float sway, float shape) {
	// Nose at +x, tail at -x. p from -1 to 1.
	float along = clamp((p.x + .92) / 1.8, 0., 1.);
	p.y += sway * (1. - along) * (1. - along);
	float wide = shape < .5 ? .30 : shape < 1.5 ? .11 : shape < 2.5 ? .52 : .34;
	float girth = wide * pow(sin(3.14159 * pow(along, .72)), .75);
	float tail = p.x < -.52 ? wide * .95 * smoothstep(-.5, -.95, p.x) : 0.;
	float edge = max(girth, tail);
	return smoothstep(.05, -.06, abs(p.y) - edge) * step(-.96, p.x) * step(p.x, .92);
}

void fragment() {
	vec2 p = UV * 2. - 1.;
	p.y = -p.y;
	float r = length(p);
	float a = 0.;
	float paint_line = 1.;
	if (mark.x < .5) {
		// A fish under the water. y how fast it beats its tail.
		float sway = .26 * sin(TIME * (3. + mark.y * 16.) + mark.z * 6.) * (.35 + mark.y);
		a = body(p * 1.08, sway, mark.w);
	} else if (mark.x < 1.5) {
		// A ring that spreads.
		float front = mix(.10, .93, sqrt(mark.y));
		float thick = mix(.10, .05, mark.y);
		a = smoothstep(thick, 0., abs(r - front)) + .55 * smoothstep(thick, 0., abs(r - front * .6));
		a *= (1. - mark.y) * smoothstep(1., .92, r);
	} else if (mark.x < 2.5) {
		// A swirl where something heavy turned.
		float turn = atan(p.y, p.x) + mark.z * 6. - TIME * 2.2 * (1. - mark.y);
		float arms = sin(turn * 2. + r * 9.);
		a = smoothstep(.25, .95, arms) * smoothstep(1., .55, r) * smoothstep(.10, .3, r) * (1. - mark.y);
	} else if (mark.x < 3.5) {
		// The water it pushes ahead of it, and the V it leaves behind.
		float back = .72 - p.x;
		float v = abs(abs(p.y) - back * .42);
		a = smoothstep(.16, .02, v) * smoothstep(-.02, .1, back) * smoothstep(1.75, .3, back);
		a = max(a, smoothstep(.17, .03, abs(length(p - vec2(.50, 0.)) - .30)) * step(.5, p.x) * 1.2);
		a *= mark.y;
	} else if (mark.x < 4.5) {
		// Broken white water.
		float n = sin(p.x * 17. + mark.z * 9.) * sin(p.y * 19. - mark.z * 5.) + .6 * sin((p.x + p.y) * 31.);
		a = smoothstep(.1, .7, n + .9 - r * 1.3 - mark.y) * smoothstep(1., .7, r) * (1. - mark.y);
	} else {
		// Where a cast would land.
		float turn = fract((atan(p.y, p.x) / 6.28318 + TIME * .05) * 8.);
		float line = smoothstep(.10, .04, abs(r - .74)) * step(.35, turn) + smoothstep(.17, .09, r);
		// A dark edge, or it is lost among the foam.
		a = max(line, .55 * max(smoothstep(.26, .10, abs(r - .74)), smoothstep(.34, .16, r)));
		paint_line = clamp(line, 0., 1.);
	}
	ALBEDO = paint.rgb * mix(.06, 1., paint_line);
	ALPHA = clamp(a, 0., 1.) * paint.a;
	TONE_LAID
}
