shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// The rocks under the lagoon (lagoon_view.gd). They are made of the light that
// falls on them: no more than a paler place in the water, with the net of the
// ripples on it, so that one has to look. light: 0 when they aren't there. lights:
// whoever carries one of their own, which shows them on a night without a moon.
// COLOR.r is a rock's own share, COLOR.g is 0 at its middle and 1 at its rim.
#include "res://art/moonlight.gdshaderinc"
uniform float light = 0.;
uniform vec4 lights[6];       // east, south, how far, how strong
varying vec3 at;
varying float carried;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	carried = 0.;
	for (int i = 0; i < 6; i++) {
		if (lights[i].w > 0.) {
			// Close by the water shines too, and they have to stand out against it.
			float far = distance(at.xz, lights[i].xy);
			carried = max(carried, lights[i].w * smoothstep(lights[i].z + .4, lights[i].z - 2.2, far) * mix(2.1, .9, smoothstep(1., 6.5, far)));
		}
	}
	VERTEX.y -= .4 * (1. - clamp(max(carried, light * 4.), 0., 1.));
}

void fragment() {
	float net = moon_net(at.xz * 1.5, TIME * .7);
	// Rounded: palest a little off the middle, and gone at the foot.
	float top = smoothstep(1.02, .30, COLOR.g);
	float grain = .82 + .18 * sin(at.x * 13. + sin(at.z * 9.) * 2. + COLOR.r * 40.);
	float breath = .88 + .12 * sin(TIME * .5 + COLOR.r * 19.);
	vec3 seen = MOON_BLUE * .16 * top + MOON_PALE * top * (.115 * grain + net * .16);
	ALBEDO = seen * max(light, carried) * mix(.62, 1.15, COLOR.r) * breath;
	ALPHA = 1.;
	TONE_ADDED
}
