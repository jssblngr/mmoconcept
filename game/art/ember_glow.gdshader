shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// The soft light about an ember in the hand (ember.gd). Always faces the
// viewer. Small and even: a torch's light belongs to lamps.gd.
uniform float heat = 1.0;
uniform float low = 0.0;
uniform float own = 0.0;      // as in ember.gdshader
uniform float pulse = 0.0;

void vertex() {
	// All four corners stand at the ember; they are drawn apart here, so that
	// they follow whatever bone holds it.
	vec4 at = MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	at.xy += UV * UV2.x;
	at.z += .06;
	POSITION = PROJECTION_MATRIX * at;
}

void fragment() {
	float d = length(UV);
	float soft = pow(max(0., 1. - d), 2.4);
	vec3 tint = mix(vec3(1., .16, .03), vec3(1., .74, .36), smoothstep(.5, 1., heat));
	float dim = smoothstep(.0, .5, low);
	tint = mix(tint, vec3(1., .43, .07), dim);
	tint = mix(tint, vec3(1., .035, .02), own);
	float glow = soft * smoothstep(.12, 1., heat) * mix(.72 * mix(1., .55, dim) * mix(1., .75, low), .62 + .75 * pulse, own);
	ALBEDO = tint * glow;
	// Light on light, but a mirror with nothing behind it (satchel.gd) has to
	// be told how much of it there is.
	ALPHA = glow * .4;
	TONE_MELTED
}
