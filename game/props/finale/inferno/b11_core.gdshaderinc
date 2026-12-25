// The light of the storm's heart on whatever flies round it. The second key light says where that is.
// It is a tall column of bright mist, so it reaches everything from the side.

vec3 core_way(vec3 at) {
	return normalize(vec3(finale_key_b.x - at.x, (finale_key_b.y - at.y) * 0.25 + 1.2, finale_key_b.z - at.z));
}

vec3 core_light(vec3 at, vec3 normal, vec3 way) {
	float far = length(at.xz - finale_key_b.xz);
	float lit = clamp((dot(normal, way) + 0.05) / 1.05, 0.0, 1.0);
	return finale_key_b_color.rgb * lit / (1.0 + far * far * 0.012);
}

// The outline of what stands before the bright mist.
vec3 core_rim(vec3 normal, vec3 view, vec3 way) {
	float edge = pow(abs(1.0 - abs(dot(normal, view))), 3.0);
	return finale_key_b_color.rgb * edge * clamp(dot(way, -view) * 0.8 + 0.3, 0.0, 1.0);
}
