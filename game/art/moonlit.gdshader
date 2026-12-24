shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// The Moon's light on somebody (moonglow.gd), over whatever they wear. It stands
// on them like water: up to their knees at first, and then higher.
#include "res://art/moonlight.gdshaderinc"
uniform float level = 0.;     // how far up them, 0 to 1
uniform float strength = 1.;
uniform float tall = 1.75;
varying vec3 at;
varying float up;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	up = (at.y - MODEL_MATRIX[3].y) / tall;
}

void fragment() {
	float line = mix(.20, 1.22, level) + .012 * sin(at.x * 9. + TIME * 1.7) + .012 * sin(at.z * 11. - TIME * 1.3);
	float under = smoothstep(line, line - .20, up) * smoothstep(0., .05, level);
	float brim = exp(-pow((up - line + .02) / .035, 2.)) * smoothstep(0., .05, level) * smoothstep(1., .9, level);
	float edge = 1. - clamp(dot(NORMAL, VIEW), 0., 1.);
	float net = moon_net(vec2(at.x - at.z * .7, at.y + at.z * .3) * 2.6, TIME * 1.3);
	vec3 glow = MOON_BLUE * (.16 + .42 * edge) + MOON_PALE * (.075 + .62 * edge * edge * edge + net * (.10 + .20 * edge));
	ALBEDO = (glow * under + MOON_PALE * brim * .65) * strength;
	ALPHA = 1.;
}
