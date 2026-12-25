shader_type spatial;
// A page written twice, under a small lamp with four kinds of light. The first writing answers to three of them.
render_mode unshaded;

uniform sampler2D inks : filter_linear_mipmap, repeat_disable; // The prayer, what ultraviolet shows, what infrared shows
uniform sampler2D dry : filter_linear_mipmap, repeat_disable; // Letters scored without ink
uniform sampler2D parchment : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 lamp = vec2(0.5, 0.4);
uniform int light = 0; // Daylight, raking, ultraviolet, infrared
uniform float power = 0.0;
uniform float aspect = 1.375;

float relief(vec2 at) {
	return texture(dry, at).r * 1.1 + texture(parchment, at * 2.3).g * 1.6 + texture(inks, at).r * 0.12;
}

void fragment() {
	vec4 ink = texture(inks, UV);
	vec3 skin = texture(parchment, UV * vec2(0.7, 0.9) + 0.2).rgb;
	float gray = dot(skin, vec3(0.33));
	float far = length((UV - lamp) * vec2(1.0, aspect));
	float spot = smoothstep(0.36, 0.06, far) * power;
	vec3 room = skin * vec3(0.24, 0.2, 0.15) * (1.0 - 0.8 * ink.r);
	vec3 lit;
	if (light == 0) {
		lit = skin * vec3(1.05, 0.98, 0.86) * (1.0 - 0.82 * ink.r) * (1.0 - 0.07 * max(ink.g, ink.b));
	} else if (light == 1) {
		float slope = relief(UV + vec2(0.0016, 0.0)) - relief(UV - vec2(0.0016, 0.0));
		lit = vec3(1.0, 0.72, 0.4) * clamp(0.36 + slope * 1.5, 0.02, 1.5) * (1.0 - 0.38 * ink.r);
	} else if (light == 2) {
		lit = mix(vec3(0.16, 0.3, 0.95), vec3(0.42, 0.72, 1.0), gray * gray) * (1.0 - 0.9 * ink.g) * (1.0 - 0.33 * ink.r) * (1.0 - 0.1 * ink.b);
	} else {
		lit = vec3(gray * 0.95) * (1.0 - 0.92 * ink.b) * (1.0 - 0.1 * ink.r) * (1.0 - 0.08 * ink.g);
	}
	ALBEDO = mix(room, lit, spot);
}
