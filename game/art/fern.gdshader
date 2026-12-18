shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D face : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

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
	float value = dot(base, vec3(0.30, 0.59, 0.11));
	if (dye == 1) base = value * vec3(1.3, 0.16, 0.06);
	if (dye == 2) base = value * vec3(1.9, 1.85, 1.68);
	if (dye == 3) base = value * vec3(0.08, 0.55, 0.58);
	if (dye == 4) base = value * vec3(3.2, 1.85, 0.62);
	if (dye == 5) base = value * vec3(0.86, 0.82, 1.05);
	if (dye == 6) base = value * vec3(0.31, 1.12, 2.8);
	if (dye == 7) base = value * vec3(1.6, 0.85, 0.52);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = pow(base, vec3(0.92));
	ROUGHNESS = 0.86 - polish * 0.5;
	SPECULAR = 0.17 + polish * 0.2;
	EMISSION = ALBEDO * (vec3(0.18, 0.15, 0.12) + rim * vec3(0.10, 0.07, 0.024));
}
