shader_type spatial;
// The plain body under the clothes (under.gd): skin and linen as painted, in their own colours,
// and the trousers that are worn over it when there is no tunic or no boots to go with them.
render_mode cull_disabled;

#include "res://art/painted_guise.gdshaderinc"
uniform vec4 trousers : source_color = vec4(.5,.5,.5,1.0);
// The clean edges of the clothes beside it are dyed as those are (painted_gear.gdshader).
uniform vec4 shirt : source_color = vec4(0.0);
uniform vec4 boots : source_color = vec4(0.0);
uniform vec3 usual = vec3(.3);

// How the face that is worn is coloured where the neck meets it, all round from the back, beside the middle one of the
// five. A corner's colour says which way round it is (sine and cosine) and how much of this it takes.
uniform vec3 beside[24];
uniform float told = 0.0;
// At the line itself both are this, for people with a skin (ends), beside the skin's own colour, and coloured by the face's own rule (painted_face.gdshader).
uniform vec3 meets[24];
uniform float ends = 0.0;
uniform vec3 face_skin_was = vec3(.6);
uniform bool face_own_skin = false;

// Metres that the most of it draws in under a cloak. How much a place does is what is left of its eighth (under.gd).
uniform float deep = 0.0;
uniform float deep_linen = 0.0;    // The shorts and the trousers, under a long back.

void vertex() {
	int kind_of = int(UV2.y*8.0+.1);
	VERTEX -= NORMAL*(kind_of==1 || kind_of==2 ? deep_linen : deep)*clamp((fract(UV2.x*8.0)-.03)/.94,0.0,1.0);
}

void fragment() {
	vec3 raw = texture(picture,UV).rgb;
	float turn = (atan(COLOR.r*2.0-1.0,COLOR.g*2.0-1.0)/TAU+.5)*24.0;
	vec3 tone = mix(vec3(1.0),mix(beside[int(turn)%24],beside[(int(turn)+1)%24],fract(turn)),told*COLOR.b);
	// A coat or a hide has its light in its look and not here, so for those it is laid on after.
	if (kind==0) {
		raw = OUTPUT_IS_SRGB ? raw*tone : pow(seen(raw,false)*tone,vec3(2.2));
	}
	vec3 now = guised(raw,UV,OUTPUT_IS_SRGB)*(kind==0 ? vec3(1.0) : tone);
	vec3 end = face_skin_was*mix(meets[int(turn)%24],meets[(int(turn)+1)%24],fract(turn));
	if (face_own_skin) {
		vec3 flush = (end/max(lightness(end),.02))/(face_skin_was/lightness(face_skin_was));
		end = lit(skin,lightness(end),lightness(face_skin_was))*mix(vec3(1.0),clamp(flush,.6,1.6),.6);
	}
	float close = ends*smoothstep(.80,.98,COLOR.b);
	now = mix(now,end,close);
	// What it is, in eighths (under.gd).
	int sort = int(UV2.y*8.0+.1);
	if (sort==2 || sort==3) {
		now = seen(dyed(raw,trousers,.478,1.0),OUTPUT_IS_SRGB);
	} else if (sort==4) {
		now = seen(dyed(raw,boots,usual.b,1.0),OUTPUT_IS_SRGB);
	} else if (sort==5) {
		now = seen(dyed(raw,shirt,usual.r,1.0),OUTPUT_IS_SRGB);
	}
	ALBEDO = OUTPUT_IS_SRGB ? now : pow(now,vec3(2.2));
	NORMAL_MAP = mix(texture(relief,UV).rgb,vec3(.5,.5,1.0),close);
	// As on a face (painted_face.gdshader): any sheen greys the skin, and the neck would not match.
	// The hands are the clothed figure's, which has some (painted_gear.gdshader).
	ROUGHNESS = .85;
	SPECULAR = .3*COLOR.a;
}
