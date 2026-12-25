// A garment in another dye: for the painted clothes (painted_gear.gdshader, painted_under.gdshader)
// and for those that are a piece of their own (painted_worn.gdshader).
float lightness(vec3 c) {
	return dot(c,vec3(.299,.587,.114));
}

// All of this is done in the picture's own space, where its light was mixed.
// The Compatibility renderer works there throughout. Any other would not.
vec3 seen(vec3 c,bool same) {
	return same ? c : pow(max(c,vec3(0.0)),vec3(1.0/2.2));
}

#ifndef GARB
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
#endif
