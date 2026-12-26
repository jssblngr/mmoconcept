// The whole picture while somebody is dazed (daze/daze.gd): the deck sways, the
// colours drain, and everything has a soft second outline that slides away from it.
// Lies under the words and panels, and is only there while it lasts.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength = 0.;     // all of it, 0 to 1
uniform float twice = 0.;        // how much of the second outline there is
uniform float soft = 0.;         // how far the first one is blurred, in pixels
uniform vec2 slide = vec2(0.);   // where the second one is, in parts of the height
uniform float roll = 0.;         // radians
uniform vec2 swell = vec2(0.);   // how far it heaves, across and up
uniform float beat = 0.;         // seconds
uniform float over = 0.;         // how much nearer it is drawn, so that no edge shows
// The Moon's light on somebody, inside which all is as it is.
uniform vec2 heart = vec2(.5);
uniform vec2 span = vec2(1.);
uniform float moon = 0.;

vec3 four(vec2 at, vec2 by) {
	// Askew, so that no weave of straight lines is left.
	vec2 a = by * vec2(1., .38);
	vec2 b = by * vec2(-.38, 1.);
	return .25 * (textureLod(screen, at + a, 0.).rgb + textureLod(screen, at - a, 0.).rgb
		+ textureLod(screen, at + b, 0.).rgb + textureLod(screen, at - b, 0.).rgb);
}

void fragment() {
	vec2 pixel = SCREEN_PIXEL_SIZE;
	float wide = pixel.y / pixel.x;
	float clear = 1. - moon * (1. - smoothstep(.72, 1.06, length((SCREEN_UV - heart) / span)));
	float s = strength * clear;
	vec2 p = (SCREEN_UV - .5) * vec2(wide, 1.);
	float a = roll * clear;
	p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p * (1. - over * clear);
	p += swell * clear * vec2(sin(p.y * 4.1 - beat * .83), sin(p.x * 3.2 + beat * 1.07));
	vec2 at = p / vec2(wide, 1.) + .5;
	vec3 first = four(at, pixel * soft * clear);
	vec2 away = slide * clear / vec2(wide, 1.);
	vec3 second = four(at - away, pixel * (.5 + 1.8 * twice));
	vec3 seen = mix(first, second, .5 * twice * clear);
	// Fire goes first: what is warm loses more than what is grey.
	float grey = dot(seen, vec3(.30, .55, .15));
	float edge = smoothstep(.30, 1.0, length(p));
	seen = mix(seen, grey * vec3(1.0, 1.13, 1.22), .84 * s);
	seen = mix(seen, vec3(.50, .56, .60) * (grey * .7 + .05), .55 * edge * s);
	COLOR = vec4(seen, 1.);
}
