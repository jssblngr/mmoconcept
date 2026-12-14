shader_type spatial;
render_mode cull_disabled;
uniform sampler2D causeway : source_color, filter_linear_mipmap, repeat_disable;
varying vec2 field;

void vertex() {
	field = VERTEX.xz * vec2(1.0,-1.0);
}

void fragment() {
	vec2 p = field - vec2(50.,28.);
	float weight = (1.-smoothstep(16.,23.,abs(p.x))) * (1.-smoothstep(18.,23.,abs(p.y)));
	weight = max(weight, (1.-smoothstep(2.,3.,abs(p.x))) * smoothstep(4.,5.,field.y));
	ALBEDO = mix(COLOR.rgb,texture(causeway,p/48.+.5).rgb,weight * (1.-step(52.,field.y)));
	ROUGHNESS = 1.;
}
