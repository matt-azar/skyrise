shader_type spatial;
// A page of LibBinderyPage as ink on paper, or as the type it is printed from.

uniform sampler2D words : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 paper : source_color = vec3(0.87, 0.81, 0.67);
uniform bool metal = false;
uniform float ink : hint_range(0.0, 1.0) = 1.0; // How much of it, or for type how far the roller has come

float dots(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 at = metal ? vec2(1.0 - UV.x, UV.y) : UV;
	float set = texture(words, at).a;
	if (metal) {
		float wet = smoothstep(UV.y - 0.04, UV.y + 0.04, ink * 1.08) * step(0.001, ink);
		vec3 lead = mix(vec3(0.10, 0.105, 0.11), vec3(0.62, 0.64, 0.66), set);
		ALBEDO = mix(lead, vec3(0.012, 0.012, 0.016), wet * mix(0.35, 0.98, set));
		METALLIC = set * (1.0 - wet) * 0.6;
		ROUGHNESS = mix(0.7, mix(0.35, 0.16, wet), set);
	} else {
		float worn = 0.84 + 0.16 * dots(UV * 700.0); // The paper shows through a little.
		ALBEDO = mix(paper * (0.97 + 0.03 * dots(UV * 240.0)), vec3(0.03, 0.027, 0.025), set * ink * worn);
		ROUGHNESS = 0.92;
		SPECULAR = 0.2;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
