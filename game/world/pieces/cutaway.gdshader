shader_type spatial;

uniform sampler2D paint : source_color;
uniform float reveal = 0.0;
varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	if (height > mix(8.2, -0.1, reveal)) {
		discard;
	}
	ALBEDO = texture(paint, UV).rgb;
}
