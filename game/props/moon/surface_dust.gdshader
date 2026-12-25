shader_type spatial;
// Dust heaped up by hand, with the look of the ground but a shape of its own.
render_mode ambient_light_disabled, specular_disabled;

#include "res://game/props/moon/moon.gdshaderinc"

uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform vec3 middle;
uniform float day = 1.0;
uniform float earthlit = 0.0;

varying vec3 place;
varying vec3 shape;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - middle;
	shape = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 fine = texture(detail, place.xz / 4.0).rgb;
	vec3 broad = texture(detail, place.xz / 23.0).rgb;
	vec3 n = normalize(normalize(shape) + vec3(fine.r - 0.5, 0.0, fine.g - 0.5) * 1.1 + vec3(broad.r - 0.5, 0.0, broad.g - 0.5) * 0.5);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = mix(vec3(0.150, 0.146, 0.140), vec3(0.42, 0.405, 0.38), clamp(0.55 + (fine.b - 0.5) * 0.5 + (broad.b - 0.5) * 0.4, 0.0, 1.0));
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * vec3(0.030, 0.035, 0.045);
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * dust(NORMAL, LIGHT, VIEW) / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : 2.0);
}
