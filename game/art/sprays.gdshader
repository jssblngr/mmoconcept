shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
varying vec2 world_xz;
#include "res://art/patches.gdshaderinc"

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	UV = (UV*.98+.01+INSTANCE_CUSTOM.xy) / vec2(4.,2.);
	// The fine leaves face many directions within each spray.
	NORMAL = (vec4(0.,.92,.39,0.) * MODEL_MATRIX).xyz / vec3(
		length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec4 ink = texture(atlas,UV,.24);
	ALBEDO = ink.rgb * COLOR.rgb * patch_tint(world_xz);
	ALPHA = ink.a;
	ALPHA_SCISSOR_THRESHOLD = .36;
	ROUGHNESS = 1.;
	TONE_PAINTED
}
