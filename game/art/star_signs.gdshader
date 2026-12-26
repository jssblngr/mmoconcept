shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;
#include "res://art/tone.gdshaderinc"
// The figures in the stars (star_signs.gd). VERTEX is a direction on the sphere
// of the sky, which the node turns; UV the corner of a star's square, or a thread's edge in x; UV2
// how bright the star, and 1 for a thread.
uniform float shown = 0.;
uniform float threads = 0.;
uniform vec3 moon = vec3(0., 1., 0.);
varying vec3 way;

void vertex() {
	vec3 toward = mat3(MODEL_MATRIX) * VERTEX;
	way = toward;
	// On the dome round the camera, wherever the camera is.
	VERTEX = mat3(VIEW_MATRIX) * (toward * 3700.);
}

void fragment() {
	float height = way.y;
	// Low down the haze takes them, and the moon stands before them.
	float clear = smoothstep(.006, .045, height) * smoothstep(.95, 1.03, distance(normalize(way), moon) / .0205);
	if (UV2.y > .5) {
		ALBEDO = vec3(.40, .52, .78) * (1. - abs(UV.x)) * threads * clear * .30;
	} else {
		float r = length(UV);
		float twinkle = .88 + .12 * sin(TIME * (2. + UV2.x * 3.) + UV2.x * 40. + height * 900.);
		float core = smoothstep(.42, .10, r) + .34 * pow(max(1. - r, 0.), 2.);
		ALBEDO = mix(vec3(.72, .84, 1.), vec3(1., .95, .84), fract(UV2.x * 7.)) * core * mix(.62, 1.15, UV2.x) * twinkle * shown * clear;
	}
	TONE_ADDED
}
