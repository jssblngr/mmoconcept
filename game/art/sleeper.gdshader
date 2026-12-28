shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
// Broken trunks of the listening wood (world/pieces/remains.gd). COLOR: red its own
// shade, green how far something under the bark has stretched it thin and pale,
// alpha moss. The bark is the woods' own sheet (tools/flora).
uniform sampler2D atlas : filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	vec3 bark = texture(atlas, UV).rgb * 1.05;
	vec2 at = (world.xy + vec2(.48, -.71) * world.z) * vec2(.31, .37);
	float stain = texture(grain, at).r;
	float fine = texture(grain, at * 4.7).r;
	vec3 color = bark * mix(.65, 1.25, stain) * COLOR.r;
	// Skin of wood: smooth, with the grain drawn out along it.
	float drawn = texture(grain, vec2(world.x * 1.7 + world.z, world.y * .22)).r;
	vec3 pale = vec3(.70, .60, .47) * (.60 + .55 * drawn) * COLOR.r * 1.15;
	color = mix(color, pale, COLOR.g);
	float moss = smoothstep(.42, .70, COLOR.a * .85 + (stain - .5) * .7 + (fine - .5) * .35) * (1. - COLOR.g);
	color = mix(color, vec3(.12, .16, .06) * (.6 + fine), moss * .8);
	ALBEDO = color;
	ROUGHNESS = mix(1., .72, COLOR.g);
	SPECULAR = .2;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	TONE_PAINTED
}
