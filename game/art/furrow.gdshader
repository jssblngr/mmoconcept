shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
// Where something heavy was dragged through the needles (furrow_view.gd). UV.x: metres
// along it. UV.y: across, from -1 to 1. COLOR.r: how old, COLOR.g: 0 at either end.
#include "res://art/weather.gdshaderinc"
#include "res://art/tone.gdshaderinc"
varying float old;
varying float end;

void vertex() {
	old = COLOR.r;
	end = COLOR.g;
}

void fragment() {
	float rough = cloud_noise(vec2(UV.x * 5., UV.y * 3.));
	float fine = cloud_noise(vec2(UV.x * 23., UV.y * 11.));
	// The edge wanders. Needles are pushed up along both sides, and between them is bare earth.
	float out_ = abs(UV.y + (rough - .5) * .34) + (fine - .5) * .22;
	float bare = 1. - smoothstep(.34, .56, out_);
	float bank = smoothstep(.40, .60, out_) * (1. - smoothstep(.72, .98, out_));
	// Fingers, or heels.
	float scored = smoothstep(.62, .9, cloud_noise(vec2(UV.x * 1.6, UV.y * 9.))) * bare;
	vec3 soil = mix(vec3(.075, .054, .040), vec3(.032, .024, .018), scored) * (.75 + .6 * fine);
	vec3 needles = vec3(.44, .285, .15) * (.55 + .9 * fine);
	ALBEDO = mix(needles, soil, bare / max(bare + bank, .001));
	NORMAL = normalize(NORMAL + TANGENT * sign(UV.y) * (bank - bare * .8) * .55);
	ROUGHNESS = 1.;
	SPECULAR = .1;
	// It goes in patches, and never all at once.
	float left = smoothstep(old * 1.25 - .25, old * 1.25, rough * .7 + fine * .3 + .02);
	ALPHA = max(bare * .9, bank * .8) * left * end * (1. - smoothstep(.8, 1., old));
	TONE_LAID_LIT
}
