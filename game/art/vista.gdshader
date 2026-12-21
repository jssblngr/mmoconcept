shader_type spatial;
render_mode cull_disabled;
// A streamed tile owns its entire footprint, even on a steep slope.
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D coverage : filter_nearest, repeat_disable;
uniform bool seam = false;

void fragment() {
	if (!seam && texture(coverage, UV).r > 0.5) {
		discard;
	}
	ALBEDO = texture(paint, UV).rgb;
	ROUGHNESS = 1.0;
}
