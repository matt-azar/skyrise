shader_type spatial;
// Continuous paper on its way up out of the printer. UV.y is how far a point
// lies past the print line, in meters. What was printed has moved that far.
render_mode cull_disabled;

uniform sampler2D page : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float printed = 0.0; // Meters that have passed the print line.
uniform float length_of_job = 0.0;
uniform float fold = 0.28;
uniform float width = 0.37;

void fragment() {
	float along = printed - UV.y; // Down the job from its first line.
	vec3 color = vec3(0.86, 0.885, 0.80);
	if (UV.y > 0.0 && along > 0.0 && along < length_of_job) {
		color = texture(page, vec2(UV.x, along / length_of_job)).rgb;
	}
	float at = mod(along, fold);
	color *= mix(1.0, 0.72, smoothstep(0.0012, 0.0004, min(at, fold - at)));
	// Sprocket holes down both edges.
	vec2 hole = vec2(min(UV.x, 1.0 - UV.x) * width - 0.0065, mod(along, 0.0127) - 0.00635);
	if (length(hole) < 0.002) {
		color *= 0.12;
	}
	color *= mix(1.0, 0.985, step(0.5, fract(along / 0.0508)));
	ALBEDO = color;
	ROUGHNESS = 0.8;
	EMISSION = color * 0.07;
}
