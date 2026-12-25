shader_type spatial;
// Vellum in the light of the level. What is gilded on it glints.
render_mode ambient_light_disabled, cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform sampler2D page : source_color, filter_linear_mipmap_anisotropic;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec4 ink = texture(page, UV);
	vec3 n = normalize(facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float gutter = smoothstep(0.0, 0.05, abs(UV.x - 0.5));
	vec3 light = finale_light(at, n, 1.0, vec2(1.0), 0.4) * mix(0.55, 1.0, gutter);
	float gold = smoothstep(0.12, 0.3, ink.r - ink.b * 1.9) * step(0.35, ink.g);
	float glint = pow(max(dot(reflect(-view, n), normalize(vec3(0.1, 0.9, 0.35))), 0.0), 8.0);
	ALBEDO = ink.rgb * 0.5;
	ROUGHNESS = 0.7;
	EMISSION = ink.rgb * light * 0.62 + gold * glint * vec3(1.0, 0.75, 0.35) * 0.6;
}
