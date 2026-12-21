// Vertex alpha is 1 on rigid pieces. Three ranges encode weighted cloth
// regions. The same offsets apply to trim and wool on either outfit shader.
instance uniform vec3 cloth_left : instance_index(0) = vec3(0.0);
instance uniform vec3 cloth_right : instance_index(1) = vec3(0.0);
instance uniform vec3 cloth_back : instance_index(2) = vec3(0.0);

vec3 cloth_offset(float mask) {
	if (mask > 0.98) return vec3(0.0);
	if (mask < 0.32) return cloth_left * (mask / 0.30);
	if (mask < 0.65) return cloth_right * ((mask - 0.33) / 0.30);
	return cloth_back * ((mask - 0.66) / 0.30);
}
