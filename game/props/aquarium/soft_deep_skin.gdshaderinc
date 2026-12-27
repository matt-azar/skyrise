// Skin for the animals of the dark: almost black, with a faint cold edge.
uniform vec3 skin_color : source_color = vec3(0.09, 0.065, 0.06);
uniform vec3 edge_color : source_color = vec3(0.05, 0.12, 0.2);
uniform float fill = 0.0; // How much of its own color shines.
uniform float seen = 1.0; // How much the edge shows.

float grain(vec3 p) {
	return fract(sin(dot(floor(p), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float cloud(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	vec2 e = vec2(0.0, 1.0);
	return mix(
		mix(mix(grain(i), grain(floor(i + e.yxx + 0.5)), f.x), mix(grain(floor(i + e.xyx + 0.5)), grain(floor(i + e.yyx + 0.5)), f.x), f.y),
		mix(mix(grain(floor(i + e.xxy + 0.5)), grain(floor(i + e.yxy + 0.5)), f.x), mix(grain(floor(i + e.xyy + 0.5)), grain(floor(i + e.yyy + 0.5)), f.x), f.y), f.z);
}

vec3 deep_shine(vec3 normal, vec3 world, vec3 camera) {
	vec3 to_camera = normalize(camera - world);
	float facing = abs(dot(normal, to_camera));
	return (edge_color * pow(1.0 - facing, 2.2) + skin_color * fill * (0.25 + 0.75 * facing) * (0.6 + 0.4 * normal.y)) * seen;
}
