shader_type spatial;
// The plain body under the clothes (under.gd): skin and underwear, in their own colours as on the
// painted outfit. While trousers are worn, their dye covers it from the waist to the ankle, where
// the clothed figure has no cloth because a tunic or a boot always hid it.
render_mode cull_disabled;

#include "res://art/painted_guise.gdshaderinc"
uniform sampler2D garments : filter_linear_mipmap, hint_default_black;   // Red: where trousers go, and how light.
uniform vec4 trousers : source_color = vec4(0.0);
uniform vec2 usual = vec2(.45,.80);                // How bright the skin and the linen are as painted.

uniform float loose = .016;                        // How far trousers stand off the leg.

void vertex() {
	VERTEX += NORMAL*loose*trousers.a*smoothstep(.35,.6,textureLod(garments,UV,2.0).r);
}

void fragment() {
	vec3 raw = texture(picture,UV).rgb;
	vec3 now = guised(raw,UV,OUTPUT_IS_SRGB);
	float hose = texture(garments,UV).r;
	float on = smoothstep(.35,.45,hose)*trousers.a;
	float light_here = lightness(raw)/mix(usual.y,usual.x,texture(look,UV).g);
	now = mix(now,trousers.rgb*.86*pow(clamp(light_here,.3,1.25),1.5)*hose,on);
	ALBEDO = OUTPUT_IS_SRGB ? now : pow(now,vec3(2.2));
	NORMAL_MAP = mix(texture(relief,UV).rgb,vec3(.5,.5,1.0),on*.7);
	ROUGHNESS = .85;
	SPECULAR = .3;
}
