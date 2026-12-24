shader_type spatial;
// Beards (game/beard.gd). The hair's own shader (../hair/hair.gdshader) step for step, so that
// a beard and the hair beside it take a colour alike, with softer edges where hairs lie on a
// bare cheek. Vertex colour: red is shade, green fades the edge, blue marks rings and cords,
// which keep their own colours, alpha is how freely the point swings.
render_mode cull_disabled, alpha_to_coverage;

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(.25,.17,.11);
// How bright the hair on the sheet is on the whole (tools/looks/beard_paint.py).
uniform vec3 painted : source_color = vec3(.480);
uniform float detail = .64;
// How much deeper the hair beside it lies in its own shadow than a beard does (beard.gd DEPTH).
uniform float hollow = 0.0;
instance uniform vec3 swing = vec3(0.0);

void vertex() {
	VERTEX += swing*COLOR.a;
	VERTEX.y += dot(swing,swing)*COLOR.a*1.2;
}

void fragment() {
	vec4 paint = texture(sheet,UV);
	float lit = dot(paint.rgb,vec3(.299,.587,.114));
	// How many dots of the sheet go into one of the screen, as a power of two. From about as
	// far as the game is played a beard is a few dozen dots, and only its shape can be read: tufts
	// and their shadows would be sparks and holes.
	vec2 span = fwidth(UV)*1024.0;
	float grain = log2(max(max(span.x,span.y),1.0));
	float far = smoothstep(2.6,5.0,grain);
	// All but the hollows of a plait, which set it off from the cloth it lies on.
	float shade = mix(COLOR.r*1.5,.98,.55*far*smoothstep(.30,.62,COLOR.r*1.5));
	float light = mix(1.0,lit/dot(painted,vec3(.299,.587,.114)),detail*(1.0-.6*far))*shade;
	float fair = smoothstep(.32,.72,dot(tint,vec3(.299,.587,.114)));
	light = mix(light,1.0+(light-1.0)*.62,fair);
	float most = max(tint.r,max(tint.g,tint.b));
	float warm = smoothstep(.06,.28,(most-min(tint.r,min(tint.g,tint.b)))/max(most,.01));
	vec3 deep = tint*mix(vec3(1.0),vec3(1.06,.98,.86),fair*warm);
	vec3 bright = tint*mix(vec3(1.0),mix(vec3(1.05,1.0,.90),vec3(1.0,.985,.95),fair),warm);
	vec3 locks = light*mix(deep,bright,smoothstep(.6,1.6,light));
	float black = 1.0-smoothstep(.06,.24,dot(tint,vec3(.299,.587,.114)));
	locks += black*(vec3(.012,.012,.014)+vec3(.060,.064,.074)*smoothstep(.55,1.5,light));
	// Red and brown hair is redder in its hollows.
	locks *= mix(vec3(1.0),vec3(1.02,.84,.74),warm*(1.0-smoothstep(.25,.75,light)));
	// Black hair loses most in its own shadow, and white hardly any.
	locks *= 1.0-hollow*(.46-.40*dot(tint,vec3(.299,.587,.114)));
	ALBEDO = clamp(mix(locks,paint.rgb*shade,step(.5,COLOR.b)),0.0,1.0);
	// Seen small, thin tips average away; give them back a little of their cover.
	float small = clamp(grain,0.0,4.0);
	ALPHA = clamp(paint.a*COLOR.g*(1.0+.28*small),0.0,1.0);
	ALPHA_SCISSOR_THRESHOLD = .42;
	ALPHA_ANTIALIASING_EDGE = .30;
	ALPHA_TEXTURE_COORDINATE = UV*1024.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = .95;
	SPECULAR = .08;
}
