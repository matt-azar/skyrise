shader_type spatial;
// Small six-sided tiles, wet in places. The red lamps shine in the wet as they do in the water.
#include "b14_lamps.gdshaderinc"

uniform sampler2D colors : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughs : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float size = 1.2;
uniform vec3 tint : source_color = vec3(1.0);
uniform float wetness = 0.0;

varying vec3 at;
varying vec3 up;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, base, 0.0);
	up = normalize(mat3(MODEL_MATRIX) * NORMAL);
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 uv = (abs(up.y) > 0.5 ? at.xz : abs(up.x) > 0.5 ? at.zy : at.xy) / size;
	vec3 color = texture(colors, uv).rgb;
	vec3 bump = texture(bumps, uv).xyz * 2.0 - 1.0;
	float lie = grain2(at.xz * 0.55 + 3.0) * 0.65 + grain2(at.xz * 1.9 + 17.0) * 0.35;
	float wet = smoothstep(0.62 - wetness, 0.72 - wetness, lie) * step(0.5, up.y);
	float damp = smoothstep(0.35 - wetness, 0.65 - wetness, lie);
	ALBEDO = color * tint * mix(1.0, 0.45, max(wet, damp * 0.7));
	ROUGHNESS = mix(texture(roughs, uv).r, 0.06, wet);
	SPECULAR = 0.5;
	if (up.y > 0.5) {
		vec2 tilt = bump.xy * mix(0.5, 0.04, wet);
		NORMAL = normalize((VIEW_MATRIX * vec4(tilt.x, 1.0, tilt.y, 0.0)).xyz);
		vec3 eye = normalize(CAMERA_POSITION_WORLD - vec3(0.0, base, 0.0) - at);
		vec3 n = normalize(vec3(bump.x * 0.05, 1.0, bump.y * 0.05) + vec3((grain2(at.xz * 2.1) - 0.5) * 0.02, 0.0, (grain2(at.zx * 2.3 + 5.0) - 0.5) * 0.02));
		float mirrors = 0.04 + 0.96 * pow(1.0 - clamp(dot(n, eye), 0.0, 1.0), 4.5);
		EMISSION = lamps_mirrored(at, reflect(-eye, n), 0.16, 0.8) * mirrors * mix(0.12 * damp, 1.5, wet);
	}
}
