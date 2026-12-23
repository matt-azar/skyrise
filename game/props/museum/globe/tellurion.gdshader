shader_type spatial;
render_mode unshaded;
// The model Earth or Moon: lit by the lamp, with the other one's shadow on it.

uniform sampler2D map : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 lamp_at; // In world space, as are the rest.
uniform vec3 other_at;
uniform float other_radius = 0.02;
uniform vec3 tint = vec3(1.0);

varying vec3 at;
varying vec3 out_way;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_way = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 to_lamp = normalize(lamp_at - at);
	float lit = smoothstep(-0.03, 0.15, dot(normalize(out_way), to_lamp));
	vec3 to_other = other_at - at;
	float along = dot(to_other, to_lamp);
	float aside = length(to_other - to_lamp * along);
	float shadow = along > 0.0 ? 1.0 - smoothstep(other_radius * 0.55, other_radius * 1.15, aside) : 0.0;
	vec3 red = tint * vec3(0.16, 0.03, 0.01) * step(0.025, other_radius); // The Earth's shadow is copper.
	vec3 color = texture(map, UV).rgb;
	ALBEDO = color * (mix(lit * 1.25, lit * 0.03, shadow) + 0.03) + red * lit * shadow;
}
