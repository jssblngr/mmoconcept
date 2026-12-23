shader_type spatial;
render_mode cull_disabled;
// The shirt, trousers and boots of a painted traveler in the colour of the gear
// they wear. The mask says how much of each garment is at a point; the paint
// keeps its own folds, weave and stitching, measured against that garment's
// usual brightness. Paint and swatches are both marked as colours, so the
// renderer hands them over alike and an unchosen shade leaves the paint exact.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D garments : filter_linear_mipmap, hint_default_black;
uniform vec3 light = vec3(.3);
uniform vec4 shirt : source_color = vec4(0.0);     // Colour, and 1 when a dye covers the paint.
uniform vec4 trousers : source_color = vec4(0.0);
uniform vec4 boots : source_color = vec4(0.0);
uniform sampler2D features : filter_linear_mipmap, hint_default_black;  // Skin, then hair.
uniform vec3 skin_usual : source_color = vec3(.6,.4,.28);
uniform vec3 hair_usual : source_color = vec3(.3,.2,.15);
uniform vec4 skin : source_color = vec4(0.0);      // Shade, and 1 when one is chosen.
uniform vec4 hair : source_color = vec4(0.0);
uniform float blush = .5;           // How much of the painting's own changes of hue stay.
uniform float tuck = 0.0;           // Metres the shirt draws in under a cloak.

const vec3 LUMA = vec3(.299,.587,.114);

vec3 dyed(vec3 under, vec4 dye, float usual, float amount) {
	float s = dot(under,LUMA)/max(usual,.02);
	// Natural dyes on wool: a little greyer than the swatch.
	float l = dot(dye.rgb,LUMA);
	vec3 c = mix(dye.rgb,vec3(l*.5+.18),.27)*mix(.94,.74,smoothstep(.35,.95,l));
	vec3 q = c*pow(max(min(s,1.0),.001),1.1)*.82+(c*.6+.1)*clamp(s-1.0,0.0,1.4)*.3;
	return mix(under,q,amount*dye.a);
}

// A shade keeps how far each point strays from the usual colour: a blush, a
// stripe, a lit curl. Hair strays in brightness more than in hue.
vec3 shaded(vec3 under, vec4 shade, vec3 usual, float hue, float amount) {
	vec3 each = under/max(usual,vec3(.03));
	float all = dot(under,LUMA)/max(dot(usual,LUMA),.03);
	vec3 stray = mix(vec3(all),each,hue);
	stray = mix(stray,1.0+(min(stray,vec3(2.6))-1.0)*.5,step(vec3(1.0),stray));
	return mix(under,shade.rgb*pow(max(stray,vec3(.001)),vec3(.92)),amount*shade.a);
}

void vertex() {
	VERTEX -= NORMAL*tuck*textureLod(garments,UV,0.0).a;
}

void fragment() {
	vec3 c = texture(paint,UV).rgb;
	vec3 worn = texture(garments,UV).rgb;
	c = dyed(c,shirt,light.r,worn.r);
	c = dyed(c,trousers,light.g,worn.g);
	c = dyed(c,boots,light.b,worn.b);
	vec3 own = texture(features,UV).rgb;
	c = shaded(c,skin,skin_usual,blush,own.r);
	c = shaded(c,hair,hair_usual,.25,own.g);
	c = clamp(c,0.0,1.0);
	ALBEDO = c;
	NORMAL_MAP = texture(relief,UV).rgb;
	ROUGHNESS = .85;
	SPECULAR = .3;
}
