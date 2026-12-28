shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// What somebody has borrowed (borrowed.gd), over whatever they wear. The Sun's is a warm
// shimmer that runs up them without a stop, and the Moon's a blue-green one that comes and
// goes slowly. Mending is gold and breathes (healing_rim.gdshader): neither may be taken for it.
uniform float strength = 0.;
uniform float moon = 0.;      // 0 the Sun's, 1 the Moon's
uniform float burst = 0.;     // 1 as it comes over them, then nothing
uniform float tall = 1.75;
uniform float shared = 0.;    // while another light has the edges
#include "res://art/healing.gdshaderinc"
varying vec3 at;
varying float up;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	up = (at.y - MODEL_MATRIX[3].y) / tall;
}

void fragment() {
	float edge = 1. - clamp(dot(NORMAL, VIEW), 0., 1.);
	float pace = mix(2.6, .55, moon);
	float sway = sin(at.x * 7. + TIME * 1.9) + sin(at.z * 8. - TIME * 1.6);
	float band = .5 + .5 * sin((up * 2.2 - TIME * pace * .42) * TAU + sway * .9);
	band = mix(band * band, band, moon);
	float wave = exp(-pow((up - (1. - burst) * 1.5) / .16, 2.)) * smoothstep(0., .1, burst);
	vec3 deep = mix(vec3(.78, .20, .02), vec3(.00, .42, .34), moon);
	vec3 pale = mix(vec3(1., .62, .20), vec3(.30, 1., .78), moon);
	vec3 glow = deep * (.16 + .30 * band + .55 * edge) + pale * edge * edge * (.30 + .75 * band);
	glow *= mix(1., .45, shared);
	ALBEDO = (glow + pale * wave * 1.1) * strength * in_the_dark(.52);
	ALPHA = 1.;
	TONE_ADDED
}
