shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
// Butterflies, dragonflies and falling leaves (ambient.gd), drawn from sums.
// INSTANCE_CUSTOM: 0 butterfly, 1 dragonfly, 2 leaf; then its own beat.
varying flat vec2 what;

void vertex() {
	what = INSTANCE_CUSTOM.xy;
	float side = abs(VERTEX.x);
	if (what.x < .5) {
		// A few beats, then a short glide.
		float t = TIME * 15. + what.y * 9.;
		float a = mix(.25, .65 + .75 * sin(t), smoothstep(-.7, -.2, sin(TIME * 1.9 + what.y * 5.)));
		VERTEX = vec3(cos(a) * VERTEX.x, sin(a) * side, VERTEX.z);
	} else if (what.x < 1.5) {
		VERTEX.y += side * .16 * sin(TIME * 70. + what.y);
	} else {
		VERTEX.y += side * side * .5;
	}
	NORMAL = vec3(0., 1., 0.);
}

void fragment() {
	vec2 p = UV * 2. - 1.;          // x across, y back
	float x = abs(p.x);
	vec3 ink = COLOR.rgb;
	if (what.x < .5) {
		float fore = length((vec2(x, p.y) - vec2(.52, -.32)) * mat2(vec2(.86, .5), vec2(-.5, .86)) / vec2(.52, .36));
		float hind = length((vec2(x, p.y) - vec2(.36, .36)) / vec2(.38, .40));
		float body = max(x / .07, abs(p.y + .02) / .52);
		if (min(min(fore, hind), body) > 1.) discard;
		float rim = smoothstep(.72, .95, min(fore, hind));
		ink = mix(ink, ink * .35, rim * .7);
		ink = mix(ink, vec3(.10, .07, .05), step(length(vec2(x, p.y) - vec2(.6, -.36)), .09));
		if (body < 1.) ink = vec3(.09, .07, .05);
	} else if (what.x < 1.5) {
		float fore = length((vec2(x, p.y) - vec2(.52, -.42)) / vec2(.48, .11));
		float hind = length((vec2(x, p.y) - vec2(.48, -.14)) / vec2(.45, .13));
		float body = max(x / mix(.10, .045, smoothstep(-.6, .1, p.y)), abs(p.y - .05) / .92);
		if (min(min(fore, hind), body) > 1.) discard;
		if (body > 1.) ink = mix(vec3(.62, .70, .72), vec3(.2), step(.86, x) * step(fore, 1.));
	} else {
		float edge = x / (.62 * sqrt(max(1. - p.y * p.y, 0.)) * mix(1., .55, smoothstep(-.2, 1., p.y)) + .001);
		if (edge > 1.) discard;
		ink *= mix(1.15, .72, smoothstep(.02, .10, x)) * mix(1., .8, edge);
	}
	ALBEDO = pow(ink, vec3(1.35));
	ROUGHNESS = .9;
	SPECULAR = .1;
	BACKLIGHT = ink * .3;
	TONE_PAINTED
}
