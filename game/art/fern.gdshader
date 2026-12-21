shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D face : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

#include "res://art/mantle_motion.gdshaderinc"

instance uniform vec3 left_ear : instance_index(3) = vec3(0.0);
instance uniform vec3 left_collar : instance_index(4) = vec3(0.0);
instance uniform vec3 left_tie : instance_index(5) = vec3(0.0);
instance uniform vec3 left_tip : instance_index(6) = vec3(0.0);
instance uniform vec3 right_ear : instance_index(7) = vec3(0.0);
instance uniform vec3 right_collar : instance_index(8) = vec3(0.0);
instance uniform vec3 right_tie : instance_index(9) = vec3(0.0);
instance uniform vec3 right_tip : instance_index(10) = vec3(0.0);
instance uniform vec3 nape : instance_index(11) = vec3(0.0);
instance uniform vec3 back_collar : instance_index(12) = vec3(0.0);
instance uniform vec3 back_plait : instance_index(13) = vec3(0.0);
instance uniform vec3 back_tie : instance_index(14) = vec3(0.0);
instance uniform vec3 back_tip : instance_index(15) = vec3(0.0);

// Piecewise interpolation along each braid, with a pinned scalp.
vec3 plait(float t, vec3 a, vec3 b, vec3 c, vec3 d) {
	if (t < 1.0) return a * t;
	if (t < 2.0) return mix(a,b,t-1.0);
	if (t < 3.0) return mix(b,c,t-2.0);
	return mix(c,d,t-3.0);
}

void vertex() {
	if (UV2.x < -1.5) {
		VERTEX += cloth_back * UV.y;
		VERTEX += UV.x > 4.0 ? mix(back_tie,back_tip,UV.x-4.0)
			: plait(UV.x,nape,back_collar,back_plait,back_tie);
	} else if (UV2.x < -0.5) {
		VERTEX += UV.y < 0.5 ? plait(UV.x,left_ear,left_collar,left_tie,left_tip)
			: plait(UV.x,right_ear,right_collar,right_tie,right_tip);
	} else if (UV2.x < 2.5) VERTEX += cloth_offset(COLOR.a);
}

void fragment() {
	vec3 base = pow(max(COLOR.rgb, vec3(0.0)), vec3(0.455));
	if (UV2.x > 2.5) {
		// A fine twill aligned with the hood. Fade threads out at play distance.
		vec2 yarn = UV * 1200.0;
		float near_view = 1.0 - smoothstep(1.4, 4.0, length(fwidth(yarn)));
		float weave = sin(yarn.x * 1.8 + yarn.y) * cos(yarn.y * 1.4);
		base *= 0.88 + 0.14 * weave * near_view;
		if (!FRONT_FACING) base *= 0.33;
	} else if (UV2.x > 1.5) {
		base *= texture(face, UV).rgb;
	} else if (UV2.x > 0.5) {
		base *= texture(cloth, UV).rgb;
	}
	int dye = int(floor((UV2.y + 0.01) * 0.5));
	float polish = UV2.y - float(dye) * 2.0;
	if (UV2.x < -0.5) {
		// Strand coordinates follow the weaving locks. Filter fine grain at distance.
		float fiber = UV2.y * 41.0;
		float detail = 1.0 - smoothstep(1.0, 3.0, fwidth(fiber));
		base *= 1.0 + detail * (0.17 * sin(fiber) + 0.08 * sin(1.7 * fiber));
		polish = 0.0;
	}
	float value = dot(base, vec3(0.30, 0.59, 0.11));
	if (dye == 1) base = value * vec3(1.3, 0.16, 0.06);
	if (dye == 2) base = value * vec3(1.9, 1.85, 1.68);
	if (dye == 3) base = value * vec3(0.08, 0.55, 0.58);
	if (dye == 4) base = value * vec3(3.2, 1.85, 0.62);
	if (dye == 5) base = value * vec3(0.86, 0.82, 1.05);
	if (dye == 6) base = value * vec3(0.31, 1.12, 2.8);
	if (dye == 7) base = value * vec3(1.6, 0.85, 0.52);
	// Fitted mantles share painted folds and embroidery.
	if (dye >= 8 && dye <= 11) {
		float thread = smoothstep(0.30, 0.62, value);
		vec3 wool = vec3(0.81, 0.36, 0.15);
		vec3 trim = vec3(1.0, 0.76, 0.36);
		if (dye == 9) {
			wool = vec3(0.37, 0.23, 0.50);
			trim = vec3(1.0, 0.86, 0.62);
		}
		if (dye == 10) wool = vec3(0.22, 0.33, 0.19);
		if (dye == 11) wool = vec3(0.15, 0.49, 0.53);
		base = min(1.0, value * 3.55) * mix(wool, trim, thread);
	}
	// Vesper's four-point stars follow the split hem in the tail's local UVs.
	if (dye == 12) {
		vec2 star = abs(vec2(fract(UV.x * 5.0) - 0.5, (UV.y - 0.917) * 11.0));
		float edge = max(star.x, star.y) + 2.75 * min(star.x, star.y);
		float aa = clamp(fwidth(edge), 0.025, 0.46);
		base = mix(base, vec3(1.0, 0.88, 0.64), 1.0 - smoothstep(0.34 - aa, 0.34 + aa, edge));
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = pow(base, vec3(0.92));
	ROUGHNESS = 0.86 - polish * 0.5;
	SPECULAR = 0.17 + polish * 0.2;
	EMISSION = ALBEDO * (vec3(0.18, 0.15, 0.12) + rim * vec3(0.10, 0.07, 0.024));
}
