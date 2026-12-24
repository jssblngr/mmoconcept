shader_type spatial;
// Hair and crests for the painted travellers (game/hair.gd). One grey sheet of
// painted locks carries all the light and strand detail; the colour is one tint.
// Vertex colour: red is shade (halved light where hair lies under hair), green
// fades the edge, blue marks ties and pins that keep their own colours (1) and cloth
// that is dyed (.75), alpha is how freely the point swings.
render_mode cull_disabled;

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(.25,.17,.11);
// How bright the hair on the sheet is on the whole (tools/looks/hair_paint.py).
uniform vec3 painted : source_color = vec3(.560);
uniform float detail = .72;
instance uniform vec3 swing = vec3(0.0);
// A headscarf's cloth. Deep madder unless another colour is chosen.
instance uniform vec3 dye : source_color = vec3(.46,.090,.075);

void vertex() {
	VERTEX += swing*COLOR.a;
	VERTEX.y += dot(swing,swing)*COLOR.a*1.2;
}

void fragment() {
	vec4 paint = texture(sheet,UV);
	vec2 span = fwidth(UV)*1024.0;
	float small = clamp(log2(max(max(span.x,span.y),1.0)),0.0,4.0);
	// Cloth, cord and gold keep their colour however small they are: the smallest
	// pictures of the sheet have hair mixed into them.
	if (COLOR.b>.5 && small>2.5) {
		paint = textureLod(sheet,UV,2.5);
	}
	float lit = dot(paint.rgb,vec3(.299,.587,.114));
	float shade = COLOR.r*1.5;
	float light = mix(1.0,lit/dot(painted,vec3(.299,.587,.114)),detail)*shade;
	// Fair hair has little shadow in it, and what there is keeps its warmth.
	float fair = smoothstep(.32,.72,dot(tint,vec3(.299,.587,.114)));
	light = mix(light,1.0+(light-1.0)*.62,fair);
	// Silver and white stay cool: only a warm colour is warmed.
	float most = max(tint.r,max(tint.g,tint.b));
	float warm = smoothstep(.06,.28,(most-min(tint.r,min(tint.g,tint.b)))/max(most,.01));
	vec3 deep = tint*mix(vec3(1.0),vec3(1.06,.98,.86),fair*warm);
	vec3 bright = tint*mix(vec3(1.0),mix(vec3(1.05,1.0,.90),vec3(1.0,.985,.95),fair),warm);
	vec3 locks = light*mix(deep,bright,smoothstep(.6,1.6,light));
	// Black hair is seen by its gloss: a cool light along the locks, and never a hole.
	float black = 1.0-smoothstep(.06,.24,dot(tint,vec3(.299,.587,.114)));
	locks += black*(vec3(.012,.012,.014)+vec3(.060,.064,.074)*smoothstep(.55,1.5,light));
	vec3 kept = paint.rgb;
	if (COLOR.b>.6 && COLOR.b<.9) {
		// The sheet says how light the cloth is, where its pattern is and where its dark
		// lines are. The pattern is cream, or dark on a pale cloth.
		vec2 print = pow(paint.gb,vec2(.4545));
		vec3 cream = mix(vec3(.72,.60,.40),dye*.16,smoothstep(.22,.42,dot(dye,vec3(.299,.587,.114))));
		kept = mix(mix(dye,cream,print.x),dye*.22,print.y)*paint.r/.66;
	}
	ALBEDO = clamp(mix(locks,kept*shade,step(.5,COLOR.b)),0.0,1.0);
	// Seen small, thin tips average away; give them back a little of their cover.
	ALPHA = clamp(paint.a*COLOR.g*(1.0+.28*small),0.0,1.0);
	ALPHA_SCISSOR_THRESHOLD = .42;
	// Light it by the shape of the head from either side of a lock.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = .95;
	SPECULAR = .08;
}
