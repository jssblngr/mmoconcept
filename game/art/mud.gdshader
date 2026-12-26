shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
#include "res://art/tone.gdshaderinc"
// The earth on somebody who has just come up out of it (mud.gd), over whatever
// they wear. It dries paler and falls off in patches.
#include "res://art/weather.gdshaderinc"
uniform float left = 1.;     // how much is still on them, 0 to 1
varying vec3 here;

void vertex() {
	here = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz - MODEL_MATRIX[3].xyz;
}

void fragment() {
	float patch_ = cloud_noise(here.xy * 9. + here.z * 7.) * .6 + cloud_noise(here.zy * 21. + here.x * 15.) * .4;
	float low = smoothstep(1.9, .1, here.y);
	float on = smoothstep(.62 - .38 * left - .10 * low * left, .72 - .34 * left - .10 * low * left, patch_);
	vec3 wet = vec3(.17, .108, .066);
	vec3 dry = vec3(.27, .20, .135);
	ALBEDO = mix(dry, wet, smoothstep(.25, .9, left)) * (.75 + .5 * patch_);
	ROUGHNESS = mix(1., .45, smoothstep(.4, 1., left));
	ALPHA = on * smoothstep(0., .08, left) * .93;
	TONE_LAID_LIT
}
