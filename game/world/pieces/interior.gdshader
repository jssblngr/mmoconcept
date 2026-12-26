shader_type spatial;
#include "res://art/tone.gdshaderinc"

// Keep the local traveller visible behind a stair or a wall.
// Only cut material in front of them, above their feet. Dither the rim
// to keep the rest of the mesh opaque and depth-tested.
uniform vec3 feet;
varying vec3 focus;
varying float above_floor;

void vertex() {
	focus = (VIEW_MATRIX * vec4(feet + vec3(0.0, 0.9, 0.0), 1.0)).xyz;
	above_floor = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - feet.y;
}

void fragment() {
	if (above_floor > 0.12 && VERTEX.z > focus.z + 0.1) {
		vec2 delta = VERTEX.xy * (focus.z / VERTEX.z) - focus.xy;
		float edge = smoothstep(0.97, 1.4, length(delta));
		float noise = fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584))));
		if (edge <= noise) {
			discard;
		}
	}
	// Held down as in cutaway.gdshader, so outside and inside agree.
	ALBEDO = COLOR.rgb * 0.87;
	// Warm tread strips and lanterns stay visible in the shadow of the well.
	if (COLOR.r > 0.98 && COLOR.g > 0.75 && COLOR.b > 0.32) {
		EMISSION = COLOR.rgb * 0.4;
	}
	TONE_PAINTED
	TONE_SHONE
}
