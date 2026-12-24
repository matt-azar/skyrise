shader_type spatial;
// The chart on Ahab's table: the printed sheet, what is drawn on it, and wrinkles
// that catch the light as the lamp above swings.
uniform sampler2D printed : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D drawn : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D wrinkles : filter_linear_mipmap;
uniform float swing = 0.0;

void fragment() {
	vec4 ink = texture(drawn, UV);
	vec2 step = vec2(1.0 / 512.0, 1.0 / 278.0);
	float here = texture(wrinkles, UV).r;
	vec2 slope = vec2(texture(wrinkles, UV + vec2(step.x, 0.0)).r - here, texture(wrinkles, UV + vec2(0.0, step.y)).r - here);
	vec3 paper = mix(texture(printed, UV).rgb, ink.rgb, ink.a);
	paper *= 1.0 + dot(slope, vec2(swing, 0.6)) * 3.0; // Gleams and shadows of lines
	ALBEDO = paper;
	EMISSION = paper * 0.1; // Keeps small print readable.
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
}
