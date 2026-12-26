shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
// Hot iron (docs/crafting/forge.md). COLOR.r is the heat of the metal here,
// halved, .g how much of the light this face would catch, .b a flaw in it.
// The steps between the colours are where forge.gd changes their names.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 at;

vec3 ink(float r, float g, float b) {
	return pow(vec3(r, g, b), vec3(2.2));
}

vec3 glow(float heat) {
	vec3 c = mix(vec3(0.), ink(.40, .05, .03), smoothstep(.12, .28, heat));
	c = mix(c, ink(.80, .13, .05), smoothstep(.27, .42, heat));
	c = mix(c, ink(1., .47, .06), smoothstep(.46, .60, heat));
	c = mix(c, ink(1., .82, .26), smoothstep(.70, .84, heat));
	return mix(c, ink(1., .97, .82), smoothstep(.94, 1.06, heat));
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	// The faces are wound either way round; their normals are right.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	float heat = COLOR.r * 2.;
	float fleck = texture(grain, at.xy * 1.9 + at.z).r;
	float lit = COLOR.g;
	// A skin of scale, that shows darkest where it is only just hot.
	float skin = smoothstep(.52, .70, fleck) * (1. - smoothstep(.75, 1., heat)) * .45;
	ALBEDO = mix(ink(.50, .50, .54), ink(.33, .30, .30), skin) * (1. - COLOR.b * .8);
	// Hot iron shows its own colour, not the sky's.
	ALBEDO *= 1. - .9 * smoothstep(.30, .60, heat);
	ROUGHNESS = .6;
	METALLIC = .25;
	EMISSION = glow(heat) * mix(.70, 1.2, lit) * (1. - skin) * (1. - COLOR.b * .85);
	TONE_PAINTED
	TONE_SHONE
}
