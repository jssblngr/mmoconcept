shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The wind's waves, worked out afresh each frame into one small picture that
// every water surface reads (0.48, sea.gd). Each wave runs at the speed its
// length gives it on real water: long ones overtake short ones, so the
// surface gathers, crosses and never repeats itself the way two sliding
// pictures do. The waves go a whole number of times across, so the picture is
// seamless.
//
// Red and green: how the surface slopes east and south for the longer waves.
// Blue and alpha: the same for the ripples on them. .5 is level.
// As light (glare): how the ripples gather sunlight on the bed.
const int LONG = 18;
const int SHORT = 26;
uniform vec4 long_[18];     // whole waves across x and y, steepness, start
uniform float long_rate[18];
uniform vec4 short_[26];
uniform float short_rate[26];
uniform bool glare = false;
global uniform vec4 sea_state;

void fragment() {
	if (glare) {
		// Light bends toward where the surface humps. How the rays close up is
		// the determinant of the way they are moved.
		vec3 bend = vec3(0.);
		for (int i = 0; i < SHORT; i++) {
			vec2 k = short_[i].xy;
			float a = dot(k, UV) * TAU - short_rate[i] * sea_state.x + short_[i].w;
			float s = sin(a);
			float c = cos(a);
			// The finest ripples are too shallow to gather any light.
			float broad = 1. / (1. + dot(k, k) * .010);
			bend += vec3(k * k, k.x * k.y) * (short_[i].z / length(k)) * broad * (c * c - s) * exp(s - 1.);
		}
		vec2 ray = vec2(0.);
		for (int j = 0; j < 2; j++) {
			vec3 b = bend * (j == 0 ? .55 : .95);
			ray[j] = .25 / max(abs((1. + b.x) * (1. + b.y) - b.z * b.z), .16);
		}
		COLOR = vec4(clamp(ray, 0., 1.), 0., 1.);
	} else {
		// Peaked crests and broad troughs, as water has: e to the sine.
		vec4 lean = vec4(0.);
		for (int i = 0; i < LONG; i++) {
			float a = dot(long_[i].xy, UV) * TAU - long_rate[i] * sea_state.x + long_[i].w;
			lean.xy += normalize(long_[i].xy) * long_[i].z * cos(a) * exp(sin(a) - 1.);
		}
		for (int i = 0; i < SHORT; i++) {
			float a = dot(short_[i].xy, UV) * TAU - short_rate[i] * sea_state.x + short_[i].w;
			lean.zw += normalize(short_[i].xy) * short_[i].z * cos(a) * exp(sin(a) - 1.);
		}
		COLOR = clamp(lean + .5, 0., 1.);
	}
}
