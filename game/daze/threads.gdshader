// Pale threads that drift in from the edges of the view (daze/daze.gd). Every ribbon
// is bent here, so nothing is sent while they move.
shader_type canvas_item;
render_mode unshaded;
uniform float grown = 0.;        // how far in they have come, 0 to 1
uniform float beat = 0.;
uniform vec2 view = vec2(1280., 720.);
uniform float light = 1.;
uniform vec2 heart = vec2(.5);
uniform vec2 span = vec2(1.);
uniform float moon = 0.;
varying float across;
varying float shows;

vec2 along(float t, vec4 seed) {
	float turn = seed.r * TAU + .05 * sin(beat * .21 + seed.g * 40.);
	vec2 out_ = vec2(cos(turn), sin(turn));
	vec2 from = out_ * vec2(.5 * view.x / view.y, .5) * 1.5;
	vec2 way = normalize(-out_ + vec2(-out_.y, out_.x) * (seed.g - .5) * 2.2);
	float far = (.42 + .62 * seed.b) * (.25 + .75 * grown);
	float bend = (seed.a - .5) * .34;
	vec2 beside = vec2(-way.y, way.x);
	float t2 = t * t;
	return from + way * far * t + beside * (bend * t2 + (.018 + .05 * t) * sin(t * (4. + 5. * seed.g) - beat * (.5 + .5 * seed.b) + seed.a * 30.));
}

void vertex() {
	float t = VERTEX.x;
	vec2 here = along(t, COLOR);
	vec2 next = along(t + .02, COLOR);
	vec2 way = normalize(next - here);
	across = VERTEX.y;
	float wide = view.y * .0024 * (1.15 - .75 * t) * (.7 + .8 * COLOR.b);
	VERTEX = (here * view.y + view * .5) + vec2(-way.y, way.x) * across * wide;
	vec2 at = VERTEX / view;
	float clear = 1. - moon * (1. - smoothstep(.72, 1.06, length((at - heart) / span)));
	shows = smoothstep(0., .8, grown) * (1. - smoothstep(.55, 1., t)) * (.35 + .65 * COLOR.g) * clear;
}

void fragment() {
	float line = 1. - smoothstep(.15, 1., abs(across));
	COLOR = vec4(vec3(.80, .86, .88) * light, line * shows * .72);
}
