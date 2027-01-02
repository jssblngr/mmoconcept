shader_type spatial;
// Hair for the painted travellers (game/hair.gd). One sheet of locks painted hair by hair
// (tools/looks/hair_strands.py) says how light each hair is (red), which one it is (green) and
// how far down the lock (blue). The colour is one tint, and the gloss runs across the hairs, as
// it does on hair and on nothing else.
// Vertex colour: red is shade (halved light where hair lies under hair), green
// fades the edge, blue marks ties and pins that keep their own colours (1) and cloth
// that is dyed (.75), alpha is how freely the point swings. The tangent is the way the hair runs.
render_mode cull_disabled, alpha_to_coverage;
#include "res://art/tone.gdshaderinc"

uniform sampler2D sheet : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint = vec3(.25,.17,.11);
// How light the hair on the sheet is on the whole.
uniform float painted = .46;
uniform float detail = .80;
uniform vec3 swing = vec3(0.0);
// A headscarf's cloth. Deep madder unless another colour is chosen.
uniform vec3 dye = vec3(.46,.090,.075);

varying vec3 along;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
// This one loses the tangent of a mesh that could take a shape and takes none (Godot 4.7.2), so there
// the way the hair runs is read from UV2. It doesn't turn with the head, but it is laid flat on the
// hair again below, and heads don't turn far.
varying vec3 run;
#endif
varying vec3 shine;
varying float slip;

const vec3 EYE = vec3(.299,.587,.114);

void vertex() {
	VERTEX += swing*COLOR.a;
	VERTEX.y += dot(swing,swing)*COLOR.a*1.2;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 way = vec3(UV2*2.0-1.0,0.0);
	way.z = 1.0-abs(way.x)-abs(way.y);
	if (way.z<0.0) {
		way.xy = (1.0-abs(way.yx))*vec2(way.x<0.0 ? -1.0 : 1.0,way.y<0.0 ? -1.0 : 1.0);
	}
	run = (MODELVIEW_MATRIX*vec4(normalize(way),0.0)).xyz;
#endif
}

// How much a hair running that way throws of a light toward the eye: all of it where the
// light meets it square, whichever side of it that is.
float gloss(vec3 way,vec3 between,float tight) {
	float d = dot(way,between);
	return pow(max(1.0-d*d,0.0),tight);
}

void fragment() {
	vec4 paint = texture(sheet,UV);
	vec2 span = fwidth(UV)*2048.0;
	float small = clamp(log2(max(max(span.x,span.y),1.0))-1.0,0.0,4.0);
	// Cloth, cord and gold keep their colour however small they are: the smallest
	// pictures of the sheet have hair mixed into them.
	if (COLOR.b>.5 && small>2.5) {
		paint = textureLod(sheet,UV,3.5);
	}
	float shade = COLOR.r*1.5;
	// No two hairs are quite the same, and they are a little darker where they grow.
	float one = paint.g-.5;
	float luma = dot(tint,EYE);
	float fair = smoothstep(.32,.72,luma);
	float light = mix(1.0,paint.r/painted,detail*mix(1.0,.72,smoothstep(.20,.60,luma)))*shade*(1.0+.22*one)*mix(.84,1.03,smoothstep(.0,.34,paint.b));
	// The painters' light falls from above and a little from whoever looks.
	vec3 normal = FRONT_FACING ? NORMAL : -NORMAL;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	along = normalize(run-normal*dot(run,normal)+normal*1e-5);
#else
	along = normalize(TANGENT);
#endif
	slip = one*.34;
	vec3 up = (VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz;
	vec3 between = normalize(up*.85+VIEW);
	float above = smoothstep(-.35,.65,dot(normal,up));
	float band = gloss(normalize(along+normal*(slip-.10)),between,26.0)*above*smoothstep(.25,.95,shade);
	float glow = gloss(normalize(along+normal*(slip+.16)),between,7.0)*above;
	float black = 1.0-smoothstep(.06,.24,luma);
	light *= .94+.16*glow+mix(.24,.42,black)*band;
	// Fair hair has little shadow in it, and what there is keeps its warmth.
	light = mix(light,1.0+(light-1.0)*.66,fair);
	// Silver and white stay cool: only a warm colour is warmed.
	float most = max(tint.r,max(tint.g,tint.b));
	float warm = smoothstep(.06,.28,(most-min(tint.r,min(tint.g,tint.b)))/max(most,.01));
	vec3 deep = tint*mix(vec3(1.0),mix(vec3(1.0,.90,.82),vec3(1.06,.96,.82),fair),warm);
	vec3 bright = tint*mix(vec3(1.0),mix(vec3(1.05,1.0,.90),vec3(1.0,.985,.95),fair),warm);
	vec3 locks = light*mix(deep,bright,smoothstep(.5,1.5,light))*(1.0+one*warm*vec3(.10,.0,-.10));
	// Black hair is seen by its gloss: a cool light along the locks, and never a hole.
	locks += black*(vec3(.012,.012,.014)+vec3(.050,.054,.064)*smoothstep(.55,1.6,light)+vec3(.072,.078,.092)*band*(.6+.8*paint.r));
	vec3 kept = paint.rgb;
	if (COLOR.b>.6 && COLOR.b<.9) {
		// The sheet says how light the cloth is, where its pattern is and where its dark
		// lines are. The pattern is cream, or dark on a pale cloth.
		vec2 print = pow(paint.gb,vec2(.4545));
		vec3 cream = mix(vec3(.72,.60,.40),dye*.16,smoothstep(.22,.42,dot(dye,EYE)));
		kept = mix(mix(dye,cream,print.x),dye*.22,print.y)*paint.r/.66;
	}
	float cloth = step(.5,COLOR.b);
	ALBEDO = clamp(mix(locks,kept*shade,cloth),0.0,1.0);
	shine = mix(vec3(.55)+tint*.6,vec3(.60),black*.6)*(1.0-cloth)*smoothstep(.20,.95,shade)*clamp(paint.r/painted,.2,1.6);
	// Seen small, thin tips average away; give them back a little of their cover.
	ALPHA = clamp(paint.a*COLOR.g*(1.0+.34*small),0.0,1.0);
	ALPHA_SCISSOR_THRESHOLD = .40;
	ALPHA_ANTIALIASING_EDGE = .28;
	ALPHA_TEXTURE_COORDINATE = UV*2048.0;
	// Light it by the shape of the head from either side of a lock.
	NORMAL = normal;
	ROUGHNESS = .95;
	SPECULAR = .0;
	TONE_PAINTED
}

void light() {
	// Light goes some way through hair, so it darkens later than skin does.
	float facing = dot(NORMAL,LIGHT);
	float lit = clamp((facing+.25)/1.25,0.0,1.0);
	vec3 much = ATTENUATION*LIGHT_COLOR/PI;
	DIFFUSE_LIGHT += lit*much;
	vec3 between = normalize(LIGHT+VIEW);
	float first = gloss(normalize(along+NORMAL*(slip-.10)),between,48.0);
	float second = gloss(normalize(along+NORMAL*(slip+.14)),between,10.0);
	SPECULAR_LIGHT += (first*.052+second*.015)*shine*lit*much;
}
