shader_type spatial;
// The plain body under the clothes (under.gd): skin and linen as painted, in their own colours,
// and the trousers that are worn over it when there is no tunic or no boots to go with them.
render_mode cull_disabled;

#include "res://art/painted_guise.gdshaderinc"
uniform vec4 trousers : source_color = vec4(.5,.5,.5,1.0);

void fragment() {
	vec3 raw = texture(picture,UV).rgb;
	vec3 now = guised(raw,UV,OUTPUT_IS_SRGB);
	if (UV2.y>.375) {
		now = trousers.rgb*lightness(seen(raw,OUTPUT_IS_SRGB))*1.75;
	}
	ALBEDO = OUTPUT_IS_SRGB ? now : pow(now,vec3(2.2));
	NORMAL_MAP = texture(relief,UV).rgb;
	ROUGHNESS = .9;
	SPECULAR = .12;
}
