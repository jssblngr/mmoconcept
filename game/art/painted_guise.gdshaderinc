// Where a traveller's own colours are worked out: for the painted outfit
// (painted_guise.gdshader) and for the clothes they wear (painted_gear.gdshader).
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D look : filter_linear_mipmap, repeat_enable, hint_default_black;
// Dark markings at 0, the coat's own colour in the middle, its pale parts at 1.
uniform sampler2D pattern : filter_linear_mipmap, repeat_enable, hint_default_black;

// Each part's new colour, and how it is as painted. A part is left alone until
// its own_ is set.
uniform vec3 hair = vec3(.3);
uniform vec3 beard = vec3(.3);
uniform vec3 skin = vec3(.6);
uniform vec3 mark = vec3(.1);
uniform vec3 pale = vec3(.9);
uniform vec3 eyes = vec3(.3);
uniform vec3 hair_was = vec3(.3);
uniform vec3 beard_was = vec3(.3);
// Below 1 where the painted hair is more spotted than shaded.
uniform float hair_even = 1.0;
uniform vec3 skin_was = vec3(.6);
uniform vec3 eyes_was = vec3(.3);
uniform bool own_hair = false;
uniform bool own_beard = false;
uniform bool own_skin = false;
uniform bool own_eyes = false;
// 0 people with hair, 1 Thoom, 2 Fen.
uniform int kind = 0;
// Only then is the look's fourth channel a beard.
uniform bool bearded = false;
uniform bool patterned = false;
// Fen: how light the painted stripes, coat and chin are. Thoom: x is the skin.
uniform vec3 tones = vec3(.2,.4,.7);
// None on a new head (painted_face.gdshader says why).
uniform float sheen = .3;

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

// A garment in another dye. The paint keeps its own folds and weave, measured against how bright it is as painted.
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

// The picture's colour here with everything they chose laid on, in the picture's own space.
vec3 guised(vec3 raw,vec2 at,bool same) {
	vec4 part = texture(look,at);
	vec3 was = seen(raw,same);
	float light = lightness(was);
	vec3 now = was;
	if (own_skin) {
		vec3 flesh;
		if (kind==0) {
			// A face keeps its own flush: where it was redder it still is.
			vec3 flush = (was/max(light,.02))/(skin_was/lightness(skin_was));
			flesh = lit(skin,light,lightness(skin_was))*mix(vec3(1.0),clamp(flush,.6,1.6),.6);
		} else {
			float tone;
			float grain;
			if (kind==1) {
				grain = part.a*2.0;
				tone = patterned ? texture(pattern,at).r : .5*smoothstep(.62,.88,light/max(part.a*2.0*tones.x,.02));
			} else {
				grain = 1.0+(part.a-.5)*1.25;
				tone = patterned ? texture(pattern,at).r :
					(light<tones.y ? .5*smoothstep(tones.x,tones.y,light) : .5+.5*smoothstep(mix(tones.y,tones.z,.25),tones.z,light));
			}
			vec3 coat = tone<.5 ? mix(mark,skin,tone*2.0) : mix(skin,pale,tone*2.0-1.0);
			if (kind==1) {
				// Some of the painted turn from green to gold stays in any colour.
				vec3 turn = (was/max(light,.02))/(skin_was/lightness(skin_was));
				float bare = tone<.35 && !patterned ? 0.0 : .3;
				flesh = lit(coat,grain*lightness(coat),lightness(coat))*mix(vec3(1.0),clamp(turn,.6,1.6),bare);
			} else {
				// In black fur each hair that catches the light is seen well before the coat under it.
				float black = 1.0-smoothstep(.08,.3,lightness(coat));
				flesh = coat*grain+black*vec3(.054,.055,.06)*grain*grain;
			}
		}
		now = mix(now,flesh,part.g);
	}
	float chin = bearded ? part.a : 0.0;
	if (own_hair) {
		now = mix(now,lit(hair,lightness(hair_was)*pow(light/lightness(hair_was),hair_even),lightness(hair_was)),part.r*(1.0-chin));
	}
	if (own_beard) {
		now = mix(now,lit(beard,light,lightness(beard_was)),part.r*chin);
	}
	if (own_eyes) {
		now = mix(now,eyes*min(pow(light/max(lightness(eyes_was),.02),.9),1.45)*(kind==1 ? 1.0 : .82),part.b);
	}
	return clamp(now,0.0,1.0);
}
