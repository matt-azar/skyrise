// The color of the sea bed, shared with the walls that go on with it.

uniform sampler2D sand_picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

vec3 sand_color(vec3 world, vec3 normal, vec3 lit, vec3 lean, float far) {
	vec2 at = world.xz;
	vec4 a = texture(grain, at * 0.23);
	float patchy = texture(grain, at * 0.041 + 0.3).r;
	vec2 slope = (a.gb - 0.5) * 2.0 * smoothstep(0.3, 0.62, patchy);
	slope += (texture(grain, at.yx * 0.83).gb - 0.5) * 0.7;
	vec3 base = texture(sand_picture, at * 0.42).rgb * mix(0.55, 1.15, patchy) * vec3(1.0, 1.02, 0.95);
	base = mix(base, vec3(0.055, 0.06, 0.05), smoothstep(0.62, 0.8, texture(grain, at * 0.12 + 0.6).r) * 0.6); // Silt
	float side = dot(slope, normalize(lean.xz + vec2(0.0001))) * clamp(length(lean.xz) / (length(lean) + 0.0001), 0.0, 1.0);
	vec3 light = lit * clamp(1.0 + side * 1.5 + slope.y * 0.35, 0.15, 2.4);
	float day = day_at(world) * (0.65 + slope.y * 0.6 + slope.x * 0.25);
	light += DAY * max(day, 0.0) * (0.35 + 1.9 * caustic(at));
	return base * light;
}
