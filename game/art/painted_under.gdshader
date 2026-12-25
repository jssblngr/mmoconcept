shader_type spatial;
// The plain body under the clothes (under.gd): skin and linen as painted, in their own colours,
// and the trousers that are worn over it when there is no tunic or no boots to go with them.
render_mode cull_disabled;

#include "res://art/painted_guise.gdshaderinc"
uniform vec4 trousers : source_color = vec4(.5,.5,.5,1.0);

// How the face that is worn is coloured where the neck meets it, all round from the back, beside the middle one of the
// five. A corner's colour says which way round it is (sine and cosine) and how much of this it takes.
uniform vec3 beside[24];
uniform float told = 0.0;
// At the line itself both are this, beside the skin's own colour, and coloured by the face's own rule (painted_face.gdshader).
uniform vec3 meets[24];
uniform vec3 face_skin_was = vec3(.6);
uniform bool face_own_skin = false;

void fragment() {
	vec3 raw = texture(picture,UV).rgb;
	float turn = (atan(COLOR.r*2.0-1.0,COLOR.g*2.0-1.0)/TAU+.5)*24.0;
	vec3 tone = mix(vec3(1.0),mix(beside[int(turn)%24],beside[(int(turn)+1)%24],fract(turn)),told*COLOR.b);
	raw = OUTPUT_IS_SRGB ? raw*tone : pow(seen(raw,false)*tone,vec3(2.2));
	vec3 now = guised(raw,UV,OUTPUT_IS_SRGB);
	vec3 end = face_skin_was*mix(meets[int(turn)%24],meets[(int(turn)+1)%24],fract(turn));
	if (face_own_skin) {
		vec3 flush = (end/max(lightness(end),.02))/(face_skin_was/lightness(face_skin_was));
		end = lit(skin,lightness(end),lightness(face_skin_was))*mix(vec3(1.0),clamp(flush,.6,1.6),.6);
	}
	float close = told*smoothstep(.80,.98,COLOR.b);
	now = mix(now,end,close);
	if (UV2.y>.375) {
		now = trousers.rgb*lightness(seen(raw,OUTPUT_IS_SRGB))*1.75;
	}
	ALBEDO = OUTPUT_IS_SRGB ? now : pow(now,vec3(2.2));
	NORMAL_MAP = mix(texture(relief,UV).rgb,vec3(.5,.5,1.0),close);
	// As on a face (painted_face.gdshader): any sheen greys the skin, and the neck would not match.
	// The hands are the clothed figure's, which has some (painted_gear.gdshader).
	ROUGHNESS = .85;
	SPECULAR = .3*COLOR.a;
}
