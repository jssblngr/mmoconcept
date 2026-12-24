shader_type spatial;
// A painted traveller in colours of their own choosing (0.60). The figure's
// picture keeps its light, folds and wear. Its look (tools/looks/masks.py) says
// where each part is: red hair or crest, green skin or fur, blue the iris. The
// fourth channel is the beard, or on Thoom and Fen the skin's own light with
// the painted markings lifted out, so that others can go on.
render_mode cull_disabled;

#include "res://art/painted_guise.gdshaderinc"

void fragment() {
	vec3 now = guised(texture(picture,UV).rgb,UV,OUTPUT_IS_SRGB);
	ALBEDO = OUTPUT_IS_SRGB ? now : pow(now,vec3(2.2));
	NORMAL_MAP = texture(relief,UV).rgb;
	ROUGHNESS = .85;
	SPECULAR = sheen;
}
