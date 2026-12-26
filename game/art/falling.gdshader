shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;
#include "res://art/tone.gdshaderinc"
// Rain and snow in the air (skies.gd). One mesh of loose cards. Each card's
// place in a box of air is its VERTEX, 0 to 1, and the box is laid end to end
// so that walking on never carries the weather along.
global uniform vec3 air_dim;
global uniform vec3 air_lamp;
uniform vec3 focus;           // the traveller
uniform vec3 run;             // how far it has all fallen and blown, metres
uniform vec3 along = vec3(0., -1., 0.); // the way it falls
uniform float amount = 0.;    // 0 to 1 of the cards
uniform float flakes = 0.;    // 0 rain, 1 snow
const vec3 BOX = vec3(46., 24., 46.);
varying float faint;
#include "res://art/roofed.gdshaderinc"

void vertex() {
	vec3 at = VERTEX * BOX + run;
	if (flakes > .5) at += vec3(sin(TIME * .9 + VERTEX.x * 60.), 0., cos(TIME * .7 + VERTEX.z * 60.)) * .35;
	vec3 middle = focus + vec3(0., 5., 0.);
	at = middle + mod(at - middle + BOX * .5, BOX) - BOX * .5;
	vec3 eye = normalize(at - CAMERA_POSITION_WORLD);
	vec2 corner = UV - .5;
	float own = UV2.y;
	vec3 off;
	if (flakes > .5) {
		off = (INV_VIEW_MATRIX[0].xyz * corner.x + INV_VIEW_MATRIX[1].xyz * corner.y) * mix(.10, .25, own * own);
	} else {
		off = along * corner.y * mix(.55, 1.15, own) + normalize(cross(along, eye)) * corner.x * .034;
	}
	vec2 rim = abs(at.xz - middle.xz) / (BOX.xz * .5);
	faint = (1. - smoothstep(.75, 1., max(rim.x, rim.y))) * step(UV2.x, amount) * mix(.55, 1., own);
	// Not through a roof, nor out of the air under one.
	if (faint > 0. && roofed(at, .01) > .5) faint = 0.;
	if (faint <= 0.) off = vec3(0.);
	VERTEX = (VIEW_MATRIX * vec4(at + off, 1.)).xyz;
}

void fragment() {
	vec3 light = air_dim * .95 + air_lamp * .35;
	float ink;
	if (flakes > .5) {
		ink = smoothstep(.5, .12, length(UV - .5)) * .92;
		ALBEDO = min(light * vec3(1.05, 1.06, 1.08), vec3(1.));
	} else {
		ink = smoothstep(.5, .1, abs(UV.x - .5)) * smoothstep(0., .35, UV.y) * smoothstep(1., .8, UV.y) * .42;
		ALBEDO = min(light * vec3(.95, 1.02, 1.10) + .04, vec3(1.));
	}
	ALPHA = ink * faint;
	TONE_LAID
}
