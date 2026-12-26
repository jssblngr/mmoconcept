shader_type spatial;
render_mode depth_draw_never, shadows_disabled, cull_disabled;
#include "res://art/tone.gdshaderinc"
// Steps in the snow (skies.gd). INSTANCE_CUSTOM: x how deep it was pressed, y
// when, in seconds, z 1 for a paw.
uniform float clock = 0.;
uniform float lasts = 60.;
varying float faint;
varying float paw;

void vertex() {
	float age = clock - INSTANCE_CUSTOM.y;
	faint = INSTANCE_CUSTOM.x * (1. - smoothstep(lasts * .5, lasts, age)) * step(0., age);
	paw = INSTANCE_CUSTOM.z;
	if (faint <= 0.) VERTEX = vec3(0.);
}

void fragment() {
	vec2 q = UV * 2. - 1.;
	// The ball of the foot and the heel, or one round pad.
	float ball = length((q - vec2(0., -.30)) / vec2(.62, .58));
	float heel = length((q - vec2(0., .58)) / vec2(.46, .34));
	float shape = mix(min(ball, heel), length(q) * 1.25, paw);
	ALBEDO = vec3(.23, .30, .43);
	ROUGHNESS = 1.;
	SPECULAR = 0.;
	ALPHA = smoothstep(1., .55, shape) * faint * .62;
	TONE_LAID_LIT
}
