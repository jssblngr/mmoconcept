shader_type spatial;
render_mode cull_disabled;
// The whole region drawn coarsely, for the view from high ground
// (vista.gd). paint holds one pixel per 2 m in the ground's colours. Not
// drawn near the traveller, where the tiles themselves are.
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 focus;
uniform float near_edge = 66.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (distance(world.xz, focus.xz) < near_edge) {
		discard;
	}
	ALBEDO = texture(paint, UV).rgb;
	ROUGHNESS = 1.0;
}
