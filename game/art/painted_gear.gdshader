shader_type spatial;
// The clothes a traveller wears, on the figure in shirt sleeves (painted.gd). The garments
// picture says how much of the shirt, trousers and boots is at a point. The paint keeps its
// own folds, weave and stitching, measured against that garment's usual brightness, so a new
// dye is only a colour. Skin, fur and markings are theirs, as on the painted outfit.
render_mode cull_disabled;

#include "res://art/painted_guise.gdshaderinc"
uniform sampler2D garments : filter_linear_mipmap, hint_default_black;
uniform vec3 usual = vec3(.3);                     // How bright each garment is as painted.
uniform vec4 shirt : source_color = vec4(0.0);     // Colour, and 1 when a dye covers the paint.
uniform vec4 trousers : source_color = vec4(0.0);
uniform vec4 boots : source_color = vec4(0.0);
uniform float tuck = 0.0;                          // Metres the shirt draws in under a cloak.

void vertex() {
	VERTEX -= NORMAL*tuck*textureLod(garments,UV,0.0).a;
}

void fragment() {
	vec3 raw = texture(picture,UV).rgb;
	vec3 worn = texture(garments,UV).rgb;
	raw = dyed(raw,shirt,usual.r,worn.r);
	raw = dyed(raw,trousers,usual.g,worn.g);
	raw = dyed(raw,boots,usual.b,worn.b);
	vec3 now = guised(raw,UV,OUTPUT_IS_SRGB);
	ALBEDO = OUTPUT_IS_SRGB ? now : pow(now,vec3(2.2));
	NORMAL_MAP = texture(relief,UV).rgb;
	ROUGHNESS = .85;
	SPECULAR = .3;
}
