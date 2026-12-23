shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
// Inside a cave nobody sees out (creator, 0.46; world/pieces/cave.gd). Drawn
// last over the whole view while the traveller is under the arch: whatever
// stands beyond the knoll's own outline, or beyond its mouth, goes black.
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D outline : repeat_disable, filter_linear;
uniform mat4 to_cave;
uniform float span = 44.;
uniform vec2 mouth;
uniform vec2 way_out;
uniform vec2 feet; // the traveller, who is never lost in it
uniform float amount : hint_range(0., 1.) = 0.;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1., 1.);
}

void fragment() {
	float depth = texture(depth_map, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, depth) * 2. - 1.;
#else
	vec3 ndc = vec3(SCREEN_UV * 2. - 1., depth);
#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.);
	vec2 at = (to_cave * INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.)).xz;
	// .5 is the outline itself, more is rock, a unit of .125 a metre.
	float rock = (texture(outline, at / span + .5).r - .5) * 8.;
	float beyond = max(1. - smoothstep(.1, .5, rock), smoothstep(-1.0, .6, dot(at - mouth, way_out)));
	beyond *= smoothstep(.45, 1.3, distance(at, feet));
	ALBEDO = vec3(0.);
	ALPHA = beyond * amount;
}
