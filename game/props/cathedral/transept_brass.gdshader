shader_type spatial;
// A brass let into a slab in the floor. The picture's red is the metal, its green what stands proud.
uniform sampler2D plate : filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
	vec3 cut = texture(plate, UV).rgb;
	vec2 step_ = vec2(1.5 / 512.0, 1.5 / 1152.0);
	float metal = smoothstep(0.35, 0.65, cut.r);
	vec2 slope = vec2(texture(plate, UV + vec2(step_.x, 0.0)).r - texture(plate, UV - vec2(step_.x, 0.0)).r, texture(plate, UV + vec2(0.0, step_.y)).r - texture(plate, UV - vec2(0.0, step_.y)).r);
	vec2 grain = fract(sin(vec2(dot(floor(UV * vec2(300.0, 680.0)), vec2(12.99, 78.23)), dot(floor(UV * vec2(300.0, 680.0)), vec2(39.35, 11.13)))) * 43758.5);
	vec3 stone = vec3(0.066, 0.07, 0.078) * (0.85 + 0.3 * grain.x);
	float line = metal * (1.0 - smoothstep(0.3, 0.7, cut.g));
	vec3 brass = mix(vec3(0.5, 0.33, 0.115), vec3(0.34, 0.22, 0.085), smoothstep(0.3, 0.9, grain.x * 0.4 + 0.5 * sin(UV.y * 9.0) * sin(UV.x * 7.0 + 1.0) + 0.4));
	ALBEDO = mix(mix(stone, brass, metal), vec3(0.03, 0.022, 0.016), line);
	METALLIC = metal * (1.0 - line) * 0.85;
	ROUGHNESS = mix(0.62, 0.36 + 0.12 * grain.y, metal * (1.0 - line));
	NORMAL = normalize(NORMAL - (TANGENT * slope.x - BINORMAL * slope.y) * 0.5);
}
