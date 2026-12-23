// The trunk above the cut, for whoever is cutting (making/felling_view.gd): it
// fades away toward the axe work, so the face of the cut can be seen from
// every side, and stays faintly there higher up, to show the lean.
shader_type spatial;
render_mode cull_disabled, depth_draw_always, shadows_disabled;
instance uniform float open = 0.0;
// Or all of it, where it stands between the camera and somebody at the next tree.
instance uniform float thin = 0.0;
varying vec3 here;

void vertex() {
	here = VERTEX;
}

void fragment() {
	ALBEDO = COLOR.rgb * .8;
	ROUGHNESS = 1.;
	SPECULAR = .1;
	ALPHA = mix(1., .55 * smoothstep(.5, 3.6, here.y), open) * (1. - .75 * thin);
}
