shader_type spatial;
// Rocks, and anything else out there that lies in the ground's own shadows.
render_mode ambient_light_disabled, specular_disabled;

#include "res://game/props/moon/moon.gdshaderinc"

uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform vec3 middle;
uniform vec3 tint : source_color = vec3(0.60, 0.58, 0.55);

varying vec3 place;
varying vec3 shape;
varying float lit;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - middle;
	shape = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	lit = texture(near_map, near_uv(place.xz)).b;
	vec3 n = normalize(shape);
	vec3 grit = texture(detail, abs(n.y) > 0.6 ? place.xz * 0.9 : place.xy * 0.9 + place.z * 0.4).rgb;
	n = normalize(n + vec3(grit.r * 2.0 - 1.0, 0.0, grit.g * 2.0 - 1.0) * 0.7);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = tint * (0.55 + 0.6 * grit.b);
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * vec3(0.022, 0.026, 0.034);
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? lit : 1.0) * max(dot(NORMAL, LIGHT), 0.0) / PI * 1.5;
}
