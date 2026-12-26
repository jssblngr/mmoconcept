shader_type spatial;
render_mode depth_draw_never, shadows_disabled, cull_disabled;
#include "res://art/tone.gdshaderinc"
// Snow trodden down into a path (skies.gd draw_paths, trails.gd). COLOR.a is how
// hard it is packed. The sheet is drawn a little nearer than it lies, so that
// the ground it is laid on never shows through.
#include "res://art/weather.gdshaderinc"
varying vec3 world;
varying float light;
varying float lying;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	light = cloud_light(world.xz);
	lying = snow_lying(world);
	NORMAL = vec3(0., 1., 0.);
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	seen.xyz *= 1. - .12 / max(length(seen.xyz), 1.);
	POSITION = PROJECTION_MATRIX * seen;
}

void fragment() {
	float fine = cloud_noise(world.xz * 2.6 + 40.);
	float lumps = cloud_noise(world.xz * 5.7 + 90.);
	float hard = COLOR.a + (fine - .5) * .30 * smoothstep(.0, .3, COLOR.a);
	float trod = smoothstep(.12, .72, hard);
	// Its sides stand in their own shade; the floor is smoother and greyer.
	float side = smoothstep(.10, .30, hard) * (1. - smoothstep(.34, .66, hard));
	ALBEDO = (snow_color(.42 + (lumps - .5) * .22) * vec3(.97, .96, .95) - vec3(.10, .08, .05) * side) * light;
	ROUGHNESS = .8;
	SPECULAR = .25;
	ALPHA = clamp(max(trod * .85, side * .55), 0., 1.) * smoothstep(1.5, 6., lying);
	TONE_LAID_LIT
}
