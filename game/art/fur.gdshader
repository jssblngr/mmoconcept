// One coat for every animal (0.48): hair, feathers, wet hide, shell, horn and
// eyes, told apart by UV2.y (tools/fauna/clay.py writes it). The picture is
// laid on from three sides in the pose the animal was modelled in, kept in UV
// and UV2.x, so the coat stays on the animal while it moves. COLOR.a is how
// shaggy it is.
shader_type spatial;
#include "res://art/tone.gdshaderinc"

uniform sampler2D coat : hint_default_white, filter_linear_mipmap, repeat_enable;
// Every animal has a paint of its own for these (beast.gd).
// A variant's own colour, and how far the coat turns toward it.
uniform vec4 dye = vec4(1.0, 1.0, 1.0, 0.0);
// Struck, hidden in mud, eyeshine.
uniform vec3 mood = vec3(0.0);
// The ground it hides in.
uniform vec3 mire = vec3(0.55, 0.50, 0.40);
// How high the water stands that it swims in. Far below everything: it is on land.
uniform float waterline = -1000.0;

const float LEG = 1.0;
const float FEATHER = 2.0;
const float SKIN = 3.0;
const float SHELL = 4.0;
const float HORN = 5.0;
const float EYE = 6.0;
const float STONE = 7.0;
const float BARK = 8.0;
const float WOOD = 9.0;

varying vec3 rest;
varying vec3 facing;
varying float kind;

void vertex() {
	kind = UV2.y;
	rest = vec3(UV, UV2.x);
	facing = NORMAL;
}

void fragment() {
	float k = floor(kind + 0.5);
	// A stone that has come loose has turned over: ask the stone, not the world.
	vec3 lay = k == STONE ? cross(dFdx(rest), dFdy(rest)) + vec3(1e-9) : facing;
	vec3 w = pow(abs(normalize(lay)), vec3(3.0));
	w /= w.x + w.y + w.z;
	vec3 color = COLOR.rgb;
	float shag = COLOR.a;
	float rough = 0.92;
	float spec = 0.22;
	float grain = 0.5;
	if (k == EYE) {
		rough = 0.06;
		spec = 0.75;
	} else {
		// Hair lies from nose to tail on the body and downward on the legs.
		vec2 side = k == LEG || k >= BARK ? rest.zy : rest.yz;
		float tile = k == FEATHER ? 2.6 : k >= SKIN ? 2.2 : 1.7;
		vec4 s = texture(coat, side * tile) * w.x + texture(coat, rest.xz * tile) * w.y + texture(coat, rest.xy * tile) * w.z;
		float broad = texture(coat, rest.yz * 0.55 + rest.xx * 0.31).a;
		color *= 0.88 + 0.24 * broad;
		if (k < FEATHER) {
			grain = s.r;
			color *= mix(1.0, 0.55 + 0.90 * grain, 0.35 + 0.55 * shag);
		} else if (k == FEATHER) {
			grain = s.g;
			color *= mix(1.0, 0.74 + 0.40 * grain, 0.3 + 0.7 * shag);
			rough = 0.85;
		} else if (k == SKIN) {
			grain = s.b;
			color *= mix(1.0, 0.70 + 0.42 * grain, 0.3 + 0.7 * shag);
			rough = 0.42;
			spec = 0.45;
		} else if (k == SHELL) {
			grain = s.b;
			color *= mix(1.0, 0.72 + 0.40 * grain, 0.2 + 0.8 * shag);
			rough = 0.46;
			spec = 0.5;
		} else if (k == STONE) {
			// Grit, from the soft mottling alone: pebbles this large look like writing.
			vec3 q = rest * 4.7;
			grain = 0.4 * s.a + 0.6 * (texture(coat, q.yz).a * w.x + texture(coat, q.xz).a * w.y + texture(coat, q.xy).a * w.z);
			color *= 0.52 + 0.92 * grain;
			rough = 0.9;
			spec = 0.3;
		} else if (k == BARK) {
			grain = s.r;
			color *= mix(1.0, 0.42 + 1.05 * grain, 0.4 + 0.5 * shag);
			rough = 0.95;
			spec = 0.15;
		} else if (k == WOOD) {
			grain = s.r;
			color *= 0.74 + 0.48 * grain;
			rough = 0.62;
			spec = 0.35;
		} else {
			color *= 0.86 + 0.24 * s.r;
			rough = 0.4;
			spec = 0.4;
		}
	}
	float light = dot(color, vec3(0.299, 0.587, 0.114));
	if (k != EYE) {
		color = mix(color, dye.rgb * (0.40 + 1.05 * light), dye.a);
		color = mix(color, mire * (0.7 + 0.5 * grain), mood.y);
	}
	if (waterline > -999.0) {
		float under = waterline - (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
		color = mix(color, vec3(0.018, 0.150, 0.125), 0.88 * smoothstep(-0.03, 0.05, under));
	}
	color = mix(color, vec3(1.0, 0.75, 0.51), mood.x);
	vec3 n = normalize(NORMAL);
	float edge = 1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	// Light catches the ends of the hair along the outline.
	float fuzz = k < SKIN ? edge * edge * edge * (0.35 + 0.5 * shag) : 0.0;
	ALBEDO = clamp(color * (1.0 + 0.55 * fuzz), 0.0, 1.0);
	if (k != EYE) {
		// Stand the hair up a little: bend the normal down the slope of its
		// height. Hair finer than a pixel would only sparkle, so it lies flat.
		float pixel = max(length(dFdx(rest)), length(dFdy(rest)));
		float seen = 1.0 - smoothstep(0.004, 0.012, pixel);
		vec3 p = VERTEX;
		vec3 dx = dFdx(p);
		vec3 dy = dFdy(p);
		vec3 r1 = cross(dy, n);
		float det = dot(dx, r1);
		float h = grain * (k == HORN || k == WOOD ? 0.002 : k == STONE ? 0.011 : k == BARK ? 0.007 : (k == FEATHER ? 0.0025 : 0.0055) * (0.4 + shag)) * seen;
		vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * cross(n, dx));
		NORMAL = normalize(abs(det) * n - g);
	} else {
		EMISSION = COLOR.rgb * mood.z;
	}
	if (mood.z < 0.0 && k >= STONE) {
		// The Moon's light on somebody: all of it shows a little, and the pale wood most.
		vec3 way = normalize((VIEW_MATRIX * vec4(mire, 0.0)).xyz);
		float lit = 0.35 + 0.65 * clamp(dot(n, way) * 0.7 + 0.3, 0.0, 1.0);
		EMISSION = mix(vec3(dot(color, vec3(0.333))), color, 0.4) * vec3(0.55, 0.76, 1.15) * -mood.z * lit * (k == WOOD ? 1.0 : 0.85);
	} else if (k == FEATHER && mood.z > 0.0) {
		// A wing with a flame behind it (beast.gd moth).
		EMISSION = color * vec3(1.0, 0.70, 0.36) * mood.z;
	} else if (k == WOOD) {
		// Pale worn wood catches a flame from further off than the rest of it
		// (grafted.gd): mood.z is how much, mire which way the flame is.
		vec3 way = normalize((VIEW_MATRIX * vec4(mire, 0.0)).xyz);
		EMISSION = COLOR.rgb * vec3(1.0, 0.66, 0.36) * mood.z * 0.42 * (0.30 + 0.70 * clamp(dot(n, way) * 0.7 + 0.3, 0.0, 1.0));
	}
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = 0.0;
	TONE_PAINTED
	TONE_SHONE
}
