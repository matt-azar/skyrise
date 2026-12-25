shader_type spatial;
render_mode cull_disabled;
// Leaves cut from the pages of worn-out books: cream paper with gray lines of print.

varying float shade;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 0.9 + at.x * 2.1 + at.z * 1.7) * 0.012 * UV.y;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.7;
	shade = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 43758.5);
}

void fragment() {
	float lines = smoothstep(0.35, 0.5, fract(UV.y * 11.0)) * step(0.14, UV.x) * step(UV.x, 0.86);
	float letters = step(0.28, fract(sin(floor(UV.x * 34.0) * 7.1 + floor(UV.y * 11.0) * 3.7 + shade * 50.0) * 437.5));
	vec3 paper = mix(vec3(0.72, 0.62, 0.42), vec3(0.62, 0.66, 0.42), shade * 0.7);
	ALBEDO = mix(paper, vec3(0.2, 0.17, 0.14), lines * letters * 0.45);
	BACKLIGHT = paper * 0.35;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
