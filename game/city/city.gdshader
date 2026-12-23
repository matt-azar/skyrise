shader_type spatial;
// Placeholder facades: a window grid with a few lit rooms. Replaced in M1.

varying vec3 world;
varying vec3 face;
varying flat float seed;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = NORMAL;
	seed = INSTANCE_CUSTOM.x;
}

void fragment() {
	float along = abs(face.x) > 0.5 ? world.z : world.x;
	vec2 cell = vec2(along / 3.2, world.y / 3.8);
	vec2 inside = fract(cell);
	// Fade the grid before it gets small enough to shimmer.
	float detail = 1.0 - smoothstep(0.15, 0.6, max(fwidth(cell.x), fwidth(cell.y)));
	float pane = step(0.22, inside.x) * step(inside.x, 0.78) * step(0.3, inside.y) * step(inside.y, 0.82);
	pane *= step(abs(face.y), 0.5) * detail;
	float chance = fract(sin(dot(floor(cell) + seed * 91.7, vec2(12.9898, 78.233))) * 43758.5453);
	ALBEDO = mix(vec3(0.17, 0.165, 0.17) * (0.7 + seed * 0.6), vec3(0.03, 0.04, 0.055), pane);
	ROUGHNESS = mix(0.95, 0.25, pane);
	EMISSION = vec3(1.0, 0.72, 0.42) * pane * step(0.985, chance) * 0.8;
}
