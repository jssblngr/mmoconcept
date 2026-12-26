// Dead spruce wood (daze/snag.gd): grey, split along the grain, pale where it broke.
shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
varying vec3 at;

float spot(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3. - 2. * f);
	return mix(mix(spot(i), spot(i + vec2(1., 0.)), f.x), mix(spot(i + vec2(0., 1.)), spot(i + 1.), f.x), f.y);
}

void vertex() { at = VERTEX; }

void fragment() {
	float round_ = atan(at.z, at.x);
	float grain = cloud(vec2(round_ * 5., at.y * 1.7)) * .6 + cloud(vec2(round_ * 13., at.y * 4.)) * .4;
	vec3 wood = mix(vec3(.17, .150, .130), vec3(.52, .485, .44), smoothstep(.25, .80, grain));
	// COLOR.r is where it is broken and pale, COLOR.g how deep in a crack it is.
	wood = mix(wood, vec3(.80, .70, .54), COLOR.r * .85);
	ALBEDO = wood * (1. - .85 * COLOR.g);
	ROUGHNESS = .95;
	SPECULAR = .15;
	TONE_PAINTED
}
