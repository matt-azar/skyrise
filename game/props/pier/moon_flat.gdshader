shader_type spatial;
render_mode unshaded, shadows_disabled;
// Painted plywood on the moon ride. Its two stage lamps are worked out here, so that a
// scene needs no real lights of its own. Some of the paint is luminous.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D luminous : filter_linear_mipmap;
uniform float power = 0.0;
uniform vec3 lamp_a;
uniform vec3 lamp_b;
uniform vec3 color_a : source_color = vec3(1.0);
uniform vec3 color_b : source_color = vec3(1.0);
uniform float strong_a = 1.0;
uniform float strong_b = 1.0;
varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec3 lamp(vec3 at, vec3 color, float strong, vec3 front) {
	vec3 to = at - place;
	float away = length(to);
	return color * strong * (0.45 + 0.55 * max(dot(front, to / away), 0.0)) / (0.42 + 0.30 * away * away);
}

void fragment() {
	vec3 front = normalize(facing);
	vec3 color = texture(paint, UV).rgb;
	float shine = texture(luminous, UV).r;
	vec3 light = lamp(lamp_a, color_a, strong_a, front) + lamp(lamp_b, color_b, strong_b, front);
	ALBEDO = color * (vec3(0.010, 0.014, 0.026) + light * power * 0.62 + shine * (0.10 + 0.75 * power));
}
