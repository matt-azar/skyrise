// What figure_carving() leaves of the carving where its marks no longer show, with one look at the picture instead of
// one from each side. Only for Low, and after figure_carving.gdshaderinc.

const vec2 CARVED_FAR = vec2(5.5, 7.2); // From where to where it takes over. On Low the marks end at the second.

// A place on a picture laid askew, so that it stretches little on any side.
vec2 askew(vec3 p) {
	return vec2(p.x + p.y * 0.55, p.z - p.y * 0.55);
}

vec3 carved_far(vec3 color, float openness, float shape, vec3 p, vec3 up, vec3 normal) {
	float stain = texture(figure_tool, askew(p * vec3(0.55, 0.4, 0.55))).a;
	float raised = max(shape, 0.0);
	color *= mix(0.6, 1.25, stain);
	color *= mix(vec3(1.0), vec3(0.30, 0.26, 0.22), clamp(grime * (max(-shape, 0.0) * 1.1 + (1.0 - openness) * 0.75 + (stain - 0.6) * 0.35), 0.0, 0.92));
	color *= 1.0 + wear * raised * 0.7;
	return mix(color, dust.rgb * (0.75 + 0.5 * stain), dust.a * smoothstep(0.35, 0.95, dot(normal, up) + (stain - 0.5) * 0.7) * openness);
}

// The carving, near and far.
vec3 carved_low(vec3 color, float openness, float shape, vec3 p, vec3 up, float far, inout vec3 normal) {
	float farther = smoothstep(CARVED_FAR.x, CARVED_FAR.y, far);
	vec3 smooth_ = normal;
	vec3 near = vec3(0.0);
	float gloss;
	float none = 0.0;
	if (farther < 1.0) {
		near = figure_carving(color, 0.0, openness, shape, p, up, far, 0.0, normal, gloss, none);
	}
	if (farther > 0.0) {
		near = mix(near, carved_far(color, openness, shape, p, up, smooth_), farther);
	}
	return near;
}
