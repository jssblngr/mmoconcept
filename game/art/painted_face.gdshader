shader_type spatial;
// A new face (game/face.gd) in colours of its own choosing. As painted_guise does
// it for the painted figures: the picture keeps its light, and the look says where
// each part is. Red is brows and lashes, green skin, blue the iris. The fourth
// channel is stubble, which is not in the picture, so a chin can be clean.
render_mode cull_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D look : filter_linear_mipmap, repeat_disable, hint_default_black;

uniform vec3 hair = vec3(.3);
uniform vec3 skin = vec3(.6);
uniform vec3 eyes = vec3(.3);
uniform vec3 stubble = vec3(.2);
uniform vec3 hair_was = vec3(.3);
uniform vec3 skin_was = vec3(.6);
uniform vec3 eyes_was = vec3(.3);
uniform bool own_hair = false;
uniform bool own_skin = false;
uniform bool own_eyes = false;
uniform float bristly = 0.0;
// The shadow of a beard, or stubble, in the same place on every new face (beard.gd): red is
// the lip, green the chin, blue the jaw, the fourth the throat, and under how much of each.
uniform sampler2D undergrowth : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform vec4 under = vec4(0.0);

// Over a bare body (under.gd) the last of it takes on one colour with the neck, all round from the back, beside the skin's.
// A corner's colour says which way round it is (sine and cosine) and how far from the neck. Dressed heads have none.
uniform vec3 meets[24];
uniform float told = 0.0;

float lightness(vec3 c) {
	return dot(c,vec3(.299,.587,.114));
}

vec3 seen(vec3 c,bool same) {
	return same ? c : pow(max(c,vec3(0.0)),vec3(1.0/2.2));
}

vec3 lit(vec3 colour,float light,float was) {
	float r = max(light,.004)/max(was,.02);
	float lift = clamp((lightness(colour)-was)*1.1,0.0,.5);
	r = max(pow(r,1.0-lift),lift*1.3);
	r = r<1.25 ? r : 1.25+(r-1.25)*.35;
	return mix(colour*r,vec3(1.0),clamp((r-1.0)*.12,0.0,.35));
}

void fragment() {
	vec4 part = texture(look,UV);
	vec3 was = seen(texture(picture,UV).rgb,OUTPUT_IS_SRGB);
	float turn = (atan(COLOR.r*2.0-1.0,COLOR.g*2.0-1.0)/TAU+.5)*24.0;
	float close = told*(1.0-smoothstep(.12,1.0,COLOR.b));
	was = mix(was,skin_was*mix(meets[int(turn)%24],meets[(int(turn)+1)%24],fract(turn)),close);
	part = mix(part,vec4(0.0,1.0,0.0,0.0),close);
	float light = lightness(was);
	vec3 now = was;
	// Between the hairs of a brow there is skin, and it takes the skin's colour.
	float gap = lightness(skin_was)-lightness(hair_was);
	float strand = part.r*mix(1.0,clamp((lightness(skin_was)*.95-light)/max(gap,.05)*1.4,0.0,1.0),smoothstep(.08,.2,gap));
	if (own_skin) {
		// It keeps its own flush: where it was redder it still is.
		vec3 flush = (was/max(light,.02))/(skin_was/lightness(skin_was));
		now = mix(now,lit(skin,light,lightness(skin_was))*mix(vec3(1.0),clamp(flush,.6,1.6),.6),max(part.g,part.r));
	}
	// Where a hair is finer than a dot, the picture has it mixed with the old skin.
	// Under a new skin only the hair's own colour may stay, or black brows get a pale edge.
	float own = lightness(hair_was);
	float bright = own_skin ? mix(light,min(light,own*1.25),smoothstep(.08,.2,gap)) : light;
	vec3 kept = own_skin ? hair_was*bright/max(own,.02) : was;
	now = mix(now,own_hair ? lit(hair,bright,own) : kept,strand);
	if (own_eyes) {
		now = mix(now,eyes*min(pow(light/max(lightness(eyes_was),.02),.9),1.45)*.82,part.b);
	}
	// Bristles stand in the same light as the cheek beneath them.
	float shade = clamp(light/max(lightness(skin_was),.02),.25,1.3);
	now = mix(now,stubble*mix(shade,1.0,.25),part.a*bristly);
	if (under!=vec4(0.0)) {
		vec4 grown = texture(undergrowth,UV)*under*(1.0-close);
		now = mix(now,stubble*mix(shade,1.0,.25),clamp(max(max(grown.r,grown.g),max(grown.b,grown.a)),0.0,1.0));
	}
	now = clamp(now,0.0,1.0);
	ALBEDO = OUTPUT_IS_SRGB ? now : pow(now,vec3(2.2));
	NORMAL_MAP = mix(texture(relief,UV).rgb,vec3(.5,.5,1.0),close);
	ROUGHNESS = .85;
	// Its light is in the picture. Any sheen shows as grey slivers where a fold turns away.
	SPECULAR = 0.0;
}
