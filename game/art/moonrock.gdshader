shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// The rocks under the lagoon (lagoon_view.gd). They are made of the light that
// falls on them: no more than a paler place in the water, with the net of the
// ripples on it, so that one has to look. light: 0 when they aren't there.
// COLOR.r is a rock's own share, COLOR.g is 0 at its middle and 1 at its rim.
#include "res://art/moonlight.gdshaderinc"
uniform float light = 0.;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	float net = moon_net(at.xz * 1.5, TIME * .7);
	// Rounded: palest a little off the middle, and gone at the foot.
	float top = smoothstep(1.02, .30, COLOR.g);
	float grain = .82 + .18 * sin(at.x * 13. + sin(at.z * 9.) * 2. + COLOR.r * 40.);
	float breath = .88 + .12 * sin(TIME * .5 + COLOR.r * 19.);
	vec3 seen = MOON_BLUE * .16 * top + MOON_PALE * top * (.115 * grain + net * .16);
	ALBEDO = seen * light * mix(.62, 1.15, COLOR.r) * breath;
	ALPHA = 1.;
}
