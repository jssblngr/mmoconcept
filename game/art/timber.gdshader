shader_type spatial;
#include "res://art/tone.gdshaderinc"
// Weathered timber (world/pieces/jetty.gd). The colour is each piece's own.
// UV is metres along the piece and across it, and the colour's alpha is a lot
// number, so that no two boards share their streaks.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 at = UV + COLOR.a * vec2(37., 11.);
	float broad = texture(grain, at * vec2(.035, .30)).r;
	float fine = texture(grain, at * vec2(.055, 1.1) + .37).r;
	vec3 wood = pow(COLOR.rgb, vec3(2.2));
	// Silver where the weather has been at it, dark along the checks.
	wood = mix(wood, vec3(dot(wood, vec3(.36, .42, .22))) * vec3(1.10, 1.06, 1.0), smoothstep(.40, .65, broad) * .5);
	wood *= .92 + .34 * broad;
	wood *= mix(.80, 1.04, smoothstep(.26, .46, fine));
	ALBEDO = wood;
	ROUGHNESS = .92;
	SPECULAR = .2;
	TONE_PAINTED
}
