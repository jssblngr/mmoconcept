shader_type spatial;
// A garment that is a piece of its own (worn.gd, tools/looks/wear.py), in its painted colours or in
// a dye. The look says how much of a dot takes the dye (red), is metal (green), and how rough it is
// (blue). There is nothing for steel to mirror here, so it is given a sky and a ground of its own.
render_mode cull_disabled;

#include "res://art/painted_dye.gdshaderinc"
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D look : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform vec4 dye : source_color = vec4(0.0);       // Colour, and 1 when a dye covers the paint.
uniform float usual = .7;                          // How bright what is dyed is as painted.
instance uniform float deep = 0.0;                       // Metres it draws in under a cloak, below 0 for one with a long back,
instance uniform float tuck = 0.0;                       // and under what is worn over it.
uniform float shine = 1.0;                         // How much of sky and ground steel shows.

void vertex() {
	VERTEX -= NORMAL*max((deep>0.0 ? deep : 0.0)*mod(UV2.x,2.0),max(-deep*COLOR.r,tuck*mod(UV2.y,2.0)));
}

void fragment() {
	vec3 part = texture(look,UV).rgb;
	vec3 now = seen(dyed(texture(picture,UV).rgb,dye,usual,part.r),OUTPUT_IS_SRGB);
	NORMAL_MAP = texture(relief,UV).rgb;
	vec3 way = normalize(TANGENT*(NORMAL_MAP.x*2.0-1.0)-BINORMAL*(NORMAL_MAP.y*2.0-1.0)+NORMAL);
	vec3 back = (INV_VIEW_MATRIX*vec4(reflect(-VIEW,way),0.0)).xyz;
	float up = smoothstep(-.35,.75,back.y);
	vec3 round_ = mix(vec3(.62,.58,.54),vec3(1.22,1.27,1.34),up);
	now *= mix(vec3(1.0),round_,part.g*shine);
	ALBEDO = OUTPUT_IS_SRGB ? now : pow(now,vec3(2.2));
	ROUGHNESS = part.b;
	SPECULAR = mix(.3,.75,part.g);
}
