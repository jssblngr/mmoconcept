// Ash bark and cut wood, by vertex colour (making/felling_view.gd). ALPHA of
// the colour is how much bark: 1 is furrowed, 0 is bare wood with its rings.
shader_type spatial;
render_mode cull_disabled;
// While you stand behind the trunk with your axe, it thins to a sieve so you
// can see the cut, your feet and the loose chip.
instance uniform float ghost = 0.0;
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
	if (ghost > 0.) {
		vec2 cell = mod(floor(FRAGCOORD.xy), 4.);
		float order = mod(cell.x * 5. + cell.y * 7. + cell.x * cell.y * 3., 16.) / 16.;
		if (order < ghost) discard;
	}
	float round_ = atan(here.z, here.x);
	float furrow = soft(vec2(round_ * 7. + soft(here.xy * 3.) * 1.5, here.y * 2.2));
	float ring = .5 + .5 * sin(length(here.xz) * 95.);
	float rough = mix(.9 + .1 * ring, .62 + .62 * furrow, COLOR.a);
	ALBEDO = COLOR.rgb * rough;
	ROUGHNESS = 1.;
	SPECULAR = .1;
}
