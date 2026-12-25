shader_type spatial;
render_mode unshaded;
// The city at dusk, seen through a gap where a brick was. It lies far away, so it moves with the eye.

uniform vec3 out_way = vec3(-1.0, 0.0, 0.0);

varying vec3 eye_to;

float dice(vec2 n) {
	return fract(sin(dot(n, vec2(41.3, 289.1))) * 43758.5);
}

void vertex() {
	eye_to = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
}

void fragment() {
	vec3 ray = normalize(eye_to);
	float ahead = max(dot(ray, out_way), 0.05);
	float across = dot(ray, vec3(-out_way.z, 0.0, out_way.x)) / ahead;
	float up = ray.y / ahead;
	vec3 color = mix(vec3(0.36, 0.30, 0.42), vec3(0.03, 0.06, 0.17), smoothstep(-0.02, 0.45, up));
	color += vec3(0.5, 0.22, 0.10) * exp(-abs(up) * 14.0) * 0.6;
	for (int i = 0; i < 4; i++) { // Rows of roofs, the nearest last and lowest
		float near = float(i);
		float wide = 0.05 + 0.035 * near;
		float block = floor(across / wide + near * 3.7);
		float roof = 0.09 - 0.085 * near + (dice(vec2(block, near)) - 0.4) * 0.16;
		if (up < roof) {
			vec3 wall = mix(vec3(0.17, 0.15, 0.25), vec3(0.02, 0.025, 0.05), near / 3.0);
			vec2 grid = vec2(across / wide * 9.0, (up - roof) / wide * 11.0);
			vec2 cell = fract(grid);
			float pane = step(0.3, cell.x) * step(0.35, cell.y);
			float on_now = step(0.72, dice(floor(grid) + near * 17.0));
			color = wall + vec3(1.0, 0.66, 0.30) * pane * on_now * (0.35 + 0.25 * near);
		}
	}
	float street = up + 0.42; // Far down, a street with its traffic
	float lane = smoothstep(0.03, 0.0, abs(across - 0.05 - street * 0.25)) * step(up, -0.12);
	color = mix(color, vec3(0.05, 0.05, 0.07), lane);
	float cars = step(0.7, fract(up * 46.0 + TIME * 0.35)) * smoothstep(0.012, 0.0, abs(across - 0.043 - street * 0.25)) * step(up, -0.12);
	float tails = step(0.7, fract(up * 46.0 - TIME * 0.3)) * smoothstep(0.012, 0.0, abs(across - 0.062 - street * 0.25)) * step(up, -0.12);
	ALBEDO = color + vec3(1.0, 0.9, 0.7) * cars + vec3(1.0, 0.12, 0.06) * tails;
}
