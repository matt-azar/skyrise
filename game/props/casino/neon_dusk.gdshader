shader_type spatial;
render_mode unshaded;
// The painted evening on the walls of the sign yard: the last of the light behind two rows of
// hills, and the stars coming out over them. Heights count from the prop's origin.
varying vec3 world;
varying float up;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value(float x, float seed) {
	float i = floor(x);
	float f = smoothstep(0.0, 1.0, fract(x));
	return mix(hash(vec2(i, seed)), hash(vec2(floor(i + 1.0 + 0.5), seed)), f);
}

void vertex() {
	up = VERTEX.y;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float along = world.x + world.z * 1.02;
	float high = clamp(up / 5.2, 0.0, 1.0);
	vec3 color = mix(vec3(0.105, 0.062, 0.135), vec3(0.012, 0.018, 0.048), smoothstep(0.12, 0.85, high));
	color += vec3(0.20, 0.075, 0.05) * exp(-pow(max(up - 1.0, 0.0) * 1.5, 1.35)) * 0.75;
	color += vec3(0.05, 0.022, 0.05) * smoothstep(0.55, 0.8, value(along * 0.35 + up * 0.8, 4.0)) * smoothstep(3.2, 1.6, up) * smoothstep(1.2, 1.8, up);
	vec2 grid = vec2(along, up) * 5.0;
	vec2 cell = floor(grid);
	float seed = hash(cell);
	vec2 spot = vec2(hash(cell + 7.0), hash(cell + 13.0)) * 0.6 + 0.2;
	float star = step(0.86, seed) * smoothstep(0.085, 0.0, length(fract(grid) - spot)) * smoothstep(1.7, 3.6, up);
	color += star * vec3(0.75, 0.72, 0.62) * (0.35 + 0.65 * hash(cell + 3.0));
	float far = 1.02 + value(along * 0.3, 1.0) * 0.55 + value(along * 1.3, 2.0) * 0.12 + value(along * 5.0, 3.0) * 0.03;
	// Flat-topped hills in front.
	float mesa = smoothstep(0.42, 0.5, value(along * 0.23 + 5.0, 9.0)) * 0.42;
	float near = 0.62 + mesa + value(along * 2.1, 6.0) * 0.07;
	color = mix(color, vec3(0.034, 0.026, 0.062), smoothstep(far + 0.012, far - 0.012, up));
	color = mix(color, vec3(0.016, 0.014, 0.034), smoothstep(near + 0.01, near - 0.01, up));
	color = mix(color, vec3(0.030, 0.025, 0.036), smoothstep(0.5, 0.0, up));
	// One road, and the few lamps along it.
	vec2 lamp = vec2(fract(along * 0.9) - 0.5, (up - 0.5 - 0.02 * sin(along)) * 1.1);
	color += step(0.35, hash(vec2(floor(along * 0.9), 2.0))) * smoothstep(0.022, 0.0, length(lamp)) * vec3(1.0, 0.6, 0.26);
	ALBEDO = color;
}
