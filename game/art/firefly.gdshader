shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://art/tone.gdshaderinc"
// Fireflies (ambient.gd): a small warm light with a glow about it that comes
// on, lingers and goes out, each to its own time.
varying float lit;
global uniform vec3 air_haze;
#include "res://art/mist.gdshaderinc"

void vertex() {
	float beat = fract(TIME * .23 + INSTANCE_CUSTOM.y * .37);
	lit = smoothstep(0., .10, beat) * (1. - smoothstep(.30, .62, beat));
	vec3 centre = (MODEL_MATRIX * vec4(0., 0., 0., 1.)).xyz;
	float size = length(MODEL_MATRIX[0].xyz) * (.55 + .45 * lit);
	vec3 p = centre + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.z) * size * 2.;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.);
}

void fragment() {
	float d = length(UV * 2. - 1.);
	float glow = pow(max(1. - d, 0.), 2.6) * .55 + smoothstep(.17, .07, d) * 1.6;
	// Faded in the colour, not in ALPHA: near a fire that throws shadows the
	// Compatibility renderer adds the card once more without its alpha, and a
	// firefly became a bright square.
	ALBEDO = COLOR.rgb * COLOR.rgb * clamp(glow * lit, 0., 1.);
	ALPHA = 1.;
	FOG = misted(VERTEX, 0.);
	TONE_ADDED
}
