// The fine-detail character trial (tools/fine.py). One material, two painted
// maps: colour with baked contact shadow (alpha cuts the hair into strands),
// and a second map holding the bump as a normal (red, green), roughness
// (blue) and metal (alpha).
shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"

uniform sampler2D albedo : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_disable;
// Development dye: multiplies everything.
uniform vec4 tint = vec4(1.0);

void fragment() {
	vec4 colour = texture(albedo, UV);
	vec4 d = texture(detail, UV);
	vec2 n = d.rg * 2.0 - 1.0;
	ALBEDO = colour.rgb * tint.rgb;
	// Inside a cloak or hood: a shadowed lining. Only cloth is that rough,
	// so hair cards and leather keep their colour from behind.
	if (!FRONT_FACING && d.b > 0.8) {
		ALBEDO *= 0.5;
	}
	NORMAL_MAP = vec3(d.rg, sqrt(max(0.0, 1.0 - dot(n, n))) * 0.5 + 0.5);
	ROUGHNESS = d.b;
	METALLIC = d.a;
	SPECULAR = 0.4;
	// Wool and linen catch a soft sheen at grazing light; leather and skin do not.
	RIM = 0.3 * smoothstep(0.8, 0.95, d.b) * (1.0 - d.a);
	RIM_TINT = 0.7;
	ALPHA = colour.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	TONE_PAINTED
}
