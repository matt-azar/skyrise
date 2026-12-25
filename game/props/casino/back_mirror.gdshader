shader_type spatial;
// The top of a one-way mirror: dark glass with the casino's light far down in it.

uniform vec3 glow : source_color = vec3(1.0, 0.72, 0.4);
uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p + seed, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	// Looks deeper than it is: things below slide against the frame.
	vec3 way = (vec4(VIEW, 0.0) * VIEW_MATRIX).xyz;
	vec2 deep = UV * vec2(1.5, 1.0) + way.xz / max(way.y, 0.25) * -0.4;
	vec3 light = vec3(0.0);
	for (int layer = 0; layer < 2; layer++) { // Lamps and signs out of focus, near ones large
		vec2 grid = deep * (layer == 0 ? 2.1 : 3.7) + float(layer) * 4.7;
		vec2 cell = floor(grid);
		vec2 at = fract(grid) - 0.5 + (vec2(hash(cell), hash(cell + 7.0)) - 0.5) * 0.45;
		float size = mix(0.12, 0.27, hash(cell + 11.0));
		vec3 tint = mix(glow, hash(cell + 5.0) < 0.5 ? vec3(0.9, 0.16, 0.08) : vec3(0.08, 0.5, 0.42), step(0.6, hash(cell + 9.0)));
		light += tint * smoothstep(size, size * 0.72, length(at)) * step(0.5, hash(cell + 3.0)) * (layer == 0 ? 0.10 : 0.16);
	}
	ALBEDO = vec3(0.012, 0.014, 0.02);
	EMISSION = light + glow * 0.02;
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
}
