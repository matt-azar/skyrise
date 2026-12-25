shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// A thread of light over a place. INSTANCE_CUSTOM holds whether it was answered, a
// number of its own, and how lately it answered.

varying vec3 state;
varying float up;
varying float strength;

void vertex() {
	state = INSTANCE_CUSTOM.xyz;
	up = VERTEX.y + 0.5;
	vec3 foot = MODEL_MATRIX[3].xyz;
	float far = distance(CAMERA_POSITION_WORLD, foot);
	// Never thinner than a dot or two of the screen.
	float wide = max(1.0, far * 0.0022) * (1.0 + state.z * state.z * 14.0) * (1.0 + state.x * 0.6);
	VERTEX.xz *= wide * (1.0 - 0.55 * up);
	VERTEX.x += sin(TIME * 0.6 + up * 5.0 + state.y * 9.0) * 1.2 * up * (1.0 - state.x);
	strength = mix(1.0 - smoothstep(900.0, 2100.0, far), 1.0, state.x) * (0.55 + 0.45 * smoothstep(20.0, 160.0, far));
}

void fragment() {
	float edge = pow(abs(dot(NORMAL, VIEW)), 1.5);
	float fade = pow(1.0 - up, 1.2) * smoothstep(0.0, 0.03, up);
	float run = mix(0.35 + 0.65 * pow(0.5 + 0.5 * sin(up * 26.0 - TIME * 2.2 + state.y * 20.0), 4.0), 0.8, state.x);
	vec3 color = mix(vec3(0.55, 0.42, 1.0), vec3(1.0, 0.80, 0.56), state.x);
	ALBEDO = color * edge * fade * run * strength * (0.9 + state.z * 1.6);
}
