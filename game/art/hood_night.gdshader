shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://art/tone.gdshaderinc"
// Under a game master's hood (painted.gd hollow): nobody, and behind nobody a few stars,
// far off. They stand still while the hood turns about them, as they would if one looked
// through it at the sky. Small and many, so that no two of them are eyes.
uniform vec3 dark = vec3(.012, .016, .02);
const float CELL = .034;      // m to a star, where there is one
varying vec2 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	// Metres across the view from where the figure stands.
	at = (MODELVIEW_MATRIX * vec4(VERTEX, 1.)).xy - (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.)).xy;
}

void fragment() {
	vec2 cell = floor(at / CELL);
	float own = hash(cell);
	vec2 middle = (cell + .25 + .5 * vec2(hash(cell + 17.), hash(cell + 41.))) * CELL;
	float size = mix(.0012, .0034, pow(hash(cell + 73.), 3.));
	// From far off a star is less than a point wide. It is drawn as one, and fainter.
	float point = max(length(fwidth(at)) * .7, .00001);
	float seen = max(size, point);
	float star = smoothstep(seen, seen * .3, length(at - middle)) * (size * size) / (seen * seen);
	star *= step(.50, own) * (.6 + .4 * sin(TIME * (.4 + own) + own * 60.));
	ALBEDO = dark + mix(vec3(1., .90, .72), vec3(.70, .80, 1.), hash(cell + 5.)) * star * .8;
	TONE_PAINTED
}
