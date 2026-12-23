shader_type spatial;
// A painted human in somebody's own colours (0.57). The figure's picture keeps
// its light, weave and wear; the cloak, hair and skin change hue where its mask
// says so (tools/painted_masks.py). Everything else is as painted.
render_mode cull_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D mask : filter_linear_mipmap, repeat_enable;
uniform vec3 wool : source_color = vec3(.6);
uniform vec3 hair : source_color = vec3(.3);
uniform vec3 skin : source_color = vec3(.7);
// How bright each part is as painted: cloak, hair, skin (painted.gd AS_PAINTED).
uniform vec3 painted : source_color = vec3(.25,.2,.45);

float lightness(vec3 c) {
	return dot(c,vec3(.299,.587,.114));
}

void fragment() {
	vec3 was = texture(picture,UV).rgb;
	vec3 part = texture(mask,UV).rgb;
	float lit = lightness(was);
	vec3 cloth = wool*mix(1.0,lit/painted.x,.85);
	vec3 locks = hair*mix(1.0,lit/painted.y,.8);
	// Skin keeps its own flush and shadow, so a face stays a face.
	vec3 flesh = was*skin/vec3(lightness(skin))*lightness(skin)/painted.z;
	flesh = mix(flesh,skin*lit/painted.z,.55);
	vec3 now = mix(was,cloth,part.r);
	now = mix(now,locks,part.g);
	now = mix(now,flesh,part.b);
	ALBEDO = clamp(now,0.0,1.0);
	NORMAL_MAP = texture(relief,UV).rgb;
	ROUGHNESS = .85;
	SPECULAR = .3;
}
