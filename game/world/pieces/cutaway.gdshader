shader_type spatial;
#include "res://art/tone.gdshaderinc"

uniform sampler2D paint;
uniform bool tinted = false;
uniform float top = 8.2;
uniform float reveal = 0.0;
varying float height;
varying vec3 world;
varying float up;
varying float lying;
#include "res://art/weather.gdshaderinc"

void vertex() {
	height = VERTEX.y;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	up = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
	lying = snow_lying(world);
}

void fragment() {
	if (height > mix(top, -0.1, reveal)) {
		discard;
	}
	// Held down a little, or the noon sun bleaches pale walls.
	ALBEDO = tinted ? COLOR.rgb * 0.87 : texture(paint, UV).rgb;
	// Snow on its roofs, as on everybody else's (art/snowed.gdshader).
	if (lying > .2 && height > 1.7) {
		float rough = cloud_noise(world.xz * 3.1 + world.y * 1.7) * .65 + cloud_noise(world.xz * 11. + 7.) * .35;
		float cover = smoothstep(0., .5, lying * .16 - rough * .8 + .05) * smoothstep(.30, .62, up + (rough - .5) * .2);
		ALBEDO = mix(ALBEDO, snow_color(.55 + .4 * rough), cover);
	}
	TONE_PAINTED
}
