shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// A lamp seen from far away (farland.gd, lighthouse_view.gd): a warm point
// that always faces the viewer and never gets smaller than a few pixels.
uniform vec3 tint = vec3(1.0, .74, .42);
uniform float dark = 1.0;       // how far night has come
uniform float wide = 1.1;       // metres across
uniform float least = .0085;    // and as a share of how far away it is
uniform float strength = 1.0;
varying float faint;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 to_eye = CAMERA_POSITION_WORLD - at;
	float far = length(to_eye);
	float size = max(wide, far * least);
	// Brought forward out of the wall it hangs on.
	at += to_eye / far * min(3.0, far * .1);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at + (right * VERTEX.x + up * VERTEX.y) * size, 1.0);
	faint = clamp(wide / size * 2.2, .55, 1.0) * (1.0 - smoothstep(900., 2600., far) * .6);
}

void fragment() {
	float d = length(UV - .5) * 2.;
	float glow = exp(-d * d * 7.) * .75 + smoothstep(.32, .0, d);
	ALBEDO = tint * glow * faint * dark * strength * (1. - smoothstep(.8, 1., d));
	TONE_ADDED
}
