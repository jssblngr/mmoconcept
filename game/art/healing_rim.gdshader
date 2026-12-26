shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;
#include "res://art/tone.gdshaderinc"
uniform float strength = 1.0;
uniform float water = 0.0;    // as in healing.gdshader
uniform float own = 0.0;
uniform float pulse = 0.0;
uniform float moonlit = 0.0;  // with the Moon's light on them it keeps to the edges (moonlit.gdshader)
#include "res://art/healing.gdshaderinc"

void fragment() {
	float beat = mix(0.5 + 0.5 * sin(TIME * 5.6), pulse, own);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// Faded in the colour, as in healing.gdshader.
	vec3 inner = mix(vec3(0.42, 0.22, 0.02), vec3(0.0, 0.17, 0.48), water);
	vec3 outer = mix(vec3(1.0, 0.82, 0.42), vec3(0.14, 0.74, 1.0), water);
	inner = mix(inner, vec3(0.16, 0.0, 0.0), own);
	outer = mix(outer, vec3(1.0, 0.07, 0.04), own);
	inner *= 1.0 - moonlit;
	ALBEDO = mix(inner, outer, edge * edge) * strength * mix(0.55 + 0.4 * beat, 0.30 + 0.45 * beat, own);
	// Brighter than the light about them, so that one can see who it is.
	ALBEDO *= mix(in_the_dark(0.5), 1.0, moonlit);
	ALPHA = 1.0;
	TONE_ADDED
}
