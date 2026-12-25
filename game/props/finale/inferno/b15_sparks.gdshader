shader_type spatial;
// Sparks that rise from the tombs and drift. Everything is worked out from the time, so they cost nothing else.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float fires : hint_range(0.0, 1.0) = 1.0;

varying flat float bright;

void vertex() {
	float id = INSTANCE_CUSTOM.x;
	float other = INSTANCE_CUSTOM.y;
	float long_ = 3.0 + 4.5 * other;
	float t = fract(TIME / long_ + id);
	float turn = floor(TIME / long_ + id) * 2.4;
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 p = root;
	p.y += t * (2.5 + 7.0 * other * other) + 0.3;
	float out_ = 0.3 + 1.3 * t;
	p.x += sin(t * 9.0 * (0.5 + id) + turn + id * 40.0) * 0.32 * out_ + (id - 0.5) * 0.9 + t * t * 1.4;
	p.z += cos(t * 7.0 * (0.5 + other) + turn * 1.7) * 0.32 * out_ + (other - 0.5) * 1.6;
	vec3 to = CAMERA_POSITION_WORLD - p;
	float far = length(to);
	to /= max(far, 0.01);
	vec3 up = normalize(vec3(cos(t * 9.0 + id * 40.0) * 0.5, 1.0, -sin(t * 7.0 + turn) * 0.4));
	vec3 right = normalize(cross(up, to) + vec3(1e-12));
	float wide = max(0.007, far * 0.0009); // Never thinner than a dot.
	p += (right * VERTEX.x + up * VERTEX.y * 2.2) * wide * 2.0;
	bright = smoothstep(0.0, 0.05, t) * (1.0 - t) * (0.6 + 0.4 * sin(TIME * 21.0 + id * 90.0)) * smoothstep(0.35, 1.0, far) * min(1.0, 0.012 / wide * 1.6) * exp(-far * 0.03);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float soft = smoothstep(0.5, 0.1, length(UV - 0.5));
	ALBEDO = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.55, 0.2), bright) * 3.2 * bright * soft * fires;
}
