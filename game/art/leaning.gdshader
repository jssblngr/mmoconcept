shader_type canvas_item;
render_mode unshaded;
// The ground of the chart in the ledger (chart.gd): green towards the Earth, gold
// towards the Sun, night towards the moon, and fog on the way there. The fog
// stops short of the moon itself. Drawn behind everything else on the chart.
uniform vec2 across = vec2(336., 330.);   // this rectangle, in pixels
uniform vec2 moon;
uniform vec2 earth;
uniform vec2 sun;
uniform vec4 green : source_color;
uniform vec4 gold : source_color;
uniform vec4 night : source_color;
uniform vec4 mist : source_color;
uniform float clear = 0.;                 // how much the fog has thinned (lean.gd)
varying float left;                       // of the whole window, which is glass on the run (satchel.gd)

void vertex() {
	left = COLOR.a;
}

float speck(vec2 p) {
	p = fract(p * vec2(.1031, .1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(speck(i), speck(i + vec2(1., 0.)), f.x), mix(speck(i + vec2(0., 1.)), speck(i + vec2(1., 1.)), f.x), f.y);
}

float drift(vec2 p) {
	return cloud(p) * .53 + cloud(p * 2.1 + 7.3) * .3 + cloud(p * 4.3 + 2.9) * .17;
}

void fragment() {
	vec2 p = UV * across;
	float high = earth.y - moon.y;
	float m = (earth.y - p.y) / high;
	float s = (p.x - earth.x) / (sun.x - earth.x) - m * .5;
	float e = 1. - m - s;
	float edge = min(e, min(m, s)) * high;
	vec3 lean = pow(max(vec3(e, s, m), 0.), vec3(1.35));
	lean /= max(lean.x + lean.y + lean.z, .001);
	vec3 ground = green.rgb * lean.x + gold.rgb * lean.y + night.rgb * lean.z;
	float solid = smoothstep(-.6, .8, edge) * .82;
	vec2 q = p * .021;
	float t = TIME * .045;
	float wisps = drift(q + vec2(t, t * .3) + .8 * drift(q * 1.4 - vec2(t * .6, 0.)));
	float thick = smoothstep(.30, .66, m + (wisps - .5) * .55);
	thick *= smoothstep(-26., 10., edge + (wisps - .5) * 22.);
	thick *= smoothstep(13., 44., distance(p, moon));
	thick *= mix(.66, .97, wisps);
	// Holes open first where it was thin already.
	thick *= 1. - clear * mix(1.35, .55, smoothstep(.3, .7, wisps));
	thick = max(thick, 0.);
	float full = thick + solid * (1. - thick);
	vec3 pale = mist.rgb * mix(.74, 1.08, wisps);
	COLOR = vec4((pale * thick + ground * solid * (1. - thick)) / max(full, .001), full * left);
}
