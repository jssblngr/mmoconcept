shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 field;

void vertex() {
	field = VERTEX.xz * vec2(1.0, -1.0);
}

void fragment() {
	vec2 p = field - vec2(50.0, 27.0);
	float patch_weight = (1.0-smoothstep(12.0, 18.0, abs(p.x))) *
		(1.0-smoothstep(17.0, 22.0, abs(p.y)));
	vec2 uv = field * 0.0625;
	float broad = texture(grain, uv).r;
	float flecks = texture(grain, uv * 6.3).r;
	float grit = texture(grain, uv * 17.0).r;
	float grain_mix = flecks * 0.65 + grit * 0.35;
	float verge = abs(p.x + 0.14*sin(p.y*.68)) + (broad-.5)*1.45 + (grain_mix-.5)*1.1;
	float worn = (1.0-smoothstep(1.12,2.18,verge))*smoothstep(4.0,5.0,field.y)*(1.0-smoothstep(51.0,51.3,field.y));
	vec3 meadow = mix(vec3(.19,.27,.17),vec3(.56,.58,.29),broad);
	vec3 soil = mix(vec3(.39,.29,.21),vec3(.81,.68,.46),grain_mix);
	float tracks = smoothstep(.08,.36,abs(abs(p.x+.11*sin(p.y*.7))-.67));
	soil *= 1.08-.14*tracks;
	vec3 paint = mix(meadow,soil,worn) * (.82+.36*grain_mix);
	patch_weight = max(patch_weight,worn);
	// Contact darkening directly under the pillars.
	float base = length(vec2(abs(p.x)-2.6,p.y));
	paint *= .63+.37*smoothstep(.43,1.52,base);
	ALBEDO = mix(COLOR.rgb, paint, patch_weight);
	ROUGHNESS = 1.0;
}
