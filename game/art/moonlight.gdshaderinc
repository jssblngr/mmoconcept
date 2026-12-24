// What the Moon's light looks like wherever it falls (moonglow.gd,
// moonpool_view.gd): silver, going over to a deep cold blue where it thins, and
// never still, because it has come off water. No green in it, so that nobody
// takes it for the font's, and no beat, which is how healing looks.
const vec3 MOON_PALE = vec3(.62, .74, 1.);
const vec3 MOON_BLUE = vec3(.10, .19, .86);

// The net of bright lines that ripples throw on whatever lies under them.
// Two sheets of slow waves cross; the light gathers where either is level.
float moon_net(vec2 p, float t) {
	vec2 q = p + .42 * vec2(sin(p.y * 1.9 + t * .7), sin(p.x * 1.7 - t * .6));
	float a = sin(q.x * 2.3 + t * .5) + sin(q.y * 2.1 - t * .43 + 1.3 * sin(q.x * 1.1));
	q = mat2(vec2(.8, .6), vec2(-.6, .8)) * p * 1.37 + .36 * vec2(sin(p.y * 2.3 - t * .5), sin(p.x * 2.6 + t * .4));
	float b = sin(q.x * 2.2 - t * .45) + sin(q.y * 2.5 + t * .52 + 1.2 * sin(q.x * 1.3));
	a = max(0., 1. - abs(a) * 1.5);
	b = max(0., 1. - abs(b) * 1.5);
	return a * a * a * .8 + b * b * b * .6 + a * b * .9;
}
