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

vec3 dyed(vec3 under,vec4 dye,float as_painted,float amount) {
	float s = lightness(under)/max(as_painted,.02);
	// Natural dyes on wool: a little greyer than the swatch.
	float l = lightness(dye.rgb);
	// White wool is never paper white, but a pale colour keeps its warmth.
	float high = max(dye.r,max(dye.g,dye.b));
	float strong = smoothstep(.06,.40,(high-min(dye.r,min(dye.g,dye.b)))/max(high,.01));
	vec3 c = mix(dye.rgb,vec3(mix(l*.8+.06,l,strong)),mix(.27,.12,strong*smoothstep(.35,.7,l)))*mix(.94,mix(.96,1.04,strong),smoothstep(.35,.95,l));
	vec3 q = c*pow(max(min(s,1.0),.001),1.1)*.82+(c*.6+.1)*clamp(s-1.0,0.0,1.4)*.3;
	return mix(under,q,amount*dye.a);
}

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
