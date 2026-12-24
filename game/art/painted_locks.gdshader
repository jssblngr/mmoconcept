shader_type spatial;
// The hair a new face comes with (face.gd): one shell with its thin edges cut out
// by the picture, in its own colour or one chosen at the mirror.
render_mode cull_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 hair = vec3(.3);
uniform vec3 hair_was = vec3(.3);
uniform bool own_hair = false;

float lightness(vec3 c) {
	return dot(c,vec3(.299,.587,.114));
}

// All of this is done in the picture's own space, where its light was mixed.
// The Compatibility renderer works there throughout. Any other would not.
vec3 seen(vec3 c,bool same) {
	return same ? c : pow(max(c,vec3(0.0)),vec3(1.0/2.2));
}

// A colour under the painted light. Pale hair and skin show less of the shadow
// than dark does, so a dark head can go white without looking like marble.
vec3 lit(vec3 colour,float light,float was) {
	float r = max(light,.004)/max(was,.02);
	float lift = clamp((lightness(colour)-was)*1.1,0.0,.5);
	r = pow(r,1.0-lift);
	// Nor are the gaps in a black braid holes in a rose one.
	r = max(r,lift*1.3);
	// A bright strand among dark hair is only a little brighter in fair.
	r = r<1.25 ? r : 1.25+(r-1.25)*.35;
	vec3 c = colour*r;
	// What is brighter than bright turns toward white.
	return mix(c,vec3(1.0),clamp((r-1.0)*.12,0.0,.35));
}

void fragment() {
	vec4 raw = texture(picture,UV);
	vec3 was = seen(raw.rgb,OUTPUT_IS_SRGB);
	vec3 now = own_hair ? clamp(lit(hair,lightness(was),lightness(hair_was)),0.0,1.0) : was;
	ALBEDO = OUTPUT_IS_SRGB ? now : pow(now,vec3(2.2));
	// Seen small, thin edges average away; give them back a little of their cover.
	vec2 span = fwidth(UV)*1024.0;
	ALPHA = clamp(raw.a*(1.0+.25*clamp(log2(max(max(span.x,span.y),1.0)),0.0,4.0)),0.0,1.0);
	ALPHA_SCISSOR_THRESHOLD = .45;
	ALPHA_ANTIALIASING_EDGE = .3;
	ALPHA_TEXTURE_COORDINATE = UV*1024.0;
	NORMAL_MAP = texture(relief,UV).rgb;
	ROUGHNESS = .85;
	SPECULAR = .3;
}
