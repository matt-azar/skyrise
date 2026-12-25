shader_type spatial;
// The last thread of smoke from a brazier, or its flame. The sheet turns to the eye round its upright.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler3D smoke_noise : repeat_enable, filter_linear;
uniform float burning = 0.0;
uniform float strength = 1.0;

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 to = CAMERA_POSITION_WORLD - middle;
	vec3 side = normalize(vec3(to.z, 0.0, -to.x));
	VERTEX = side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
}

void fragment() {
	float up = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	if (burning > 0.5) {
		vec3 n = textureLod(smoke_noise, vec3(x * 0.22 + 0.3, up * 0.30 - TIME * 0.55, TIME * 0.12), 0.0).rgb;
		float body = 1.0 - abs(x + (n.g - 0.5) * 0.7 * up) * (1.25 + up * 2.6) - up * 0.85 + (n.r - 0.5) * 0.9 * (0.3 + up);
		float hot = smoothstep(0.0, 0.55, body) * strength;
		ALBEDO = mix(vec3(1.0, 0.20, 0.02), vec3(1.0, 0.78, 0.36), hot) * (0.7 + 2.0 * hot);
		ALPHA = smoothstep(0.0, 0.25, body) * strength * smoothstep(0.0, 0.06, up);
	} else {
		float wander = (textureLod(smoke_noise, vec3(0.2, up * 0.35 - TIME * 0.035, TIME * 0.01), 0.0).g - 0.5) * 1.5 * up + 0.35 * up * up;
		float wide = 0.05 + 0.42 * up;
		float off = (x - wander) / wide;
		vec3 n = textureLod(smoke_noise, vec3(off * 0.16, up * 0.8 - TIME * 0.09, 0.4 + TIME * 0.012), 0.0).rgb;
		float body = smoothstep(1.0, 0.1, abs(off)) * smoothstep(0.30, 0.85, n.r + 0.25 * (1.0 - up));
		ALBEDO = mix(vec3(0.10, 0.075, 0.085), vec3(0.42, 0.36, 0.37), n.r * smoothstep(1.2, -0.6, off));
		ALPHA = body * strength * 0.72 * smoothstep(1.0, 0.5, up) * smoothstep(0.0, 0.03, up);
	}
}
