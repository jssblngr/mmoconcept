// Ash bark and cut wood, by vertex colour (making/felling_view.gd). ALPHA of
// the colour is how much bark: 1 is furrowed, 0 is bare wood with its rings.
shader_type spatial;
render_mode cull_disabled;
// For whoever is at the cut, bare wood shows by its own light: the work is
// done in the shade of the tree.
instance uniform float lit = 0.0;
varying vec3 here;

void vertex() {
	here = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0., 1., fract(p));
	return mix(mix(hash(i), hash(i + vec2(1., 0.)), f.x), mix(hash(i + vec2(0., 1.)), hash(i + vec2(1., 1.)), f.x), f.y);
}

void fragment() {
	float round_ = atan(here.z, here.x);
	float furrow = soft(vec2(round_ * 7. + soft(here.xy * 3.) * 1.5, here.y * 2.2));
	float ring = .5 + .5 * sin(length(here.xz) * 95.);
	float rough = mix(.9 + .1 * ring, .62 + .62 * furrow, COLOR.a);
	ALBEDO = COLOR.rgb * rough;
	float own = (1. - COLOR.a) * lit;
	EMISSION = ALBEDO * own;
	ALBEDO *= 1. - .7 * own;
	ROUGHNESS = 1.;
	SPECULAR = .1;
}
