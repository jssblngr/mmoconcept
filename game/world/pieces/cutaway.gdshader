shader_type spatial;

uniform sampler2D paint : source_color;
uniform bool tinted = false;
uniform float top = 8.2;
uniform float reveal = 0.0;
varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	if (height > mix(top, -0.1, reveal)) {
		discard;
	}
	// Held down a little, or the noon sun bleaches pale walls.
	ALBEDO = tinted ? COLOR.rgb * 0.87 : texture(paint, UV).rgb;
}
