shader_type spatial;
// Glazed tile that has stood in water for years: slime at the waterline, runs of rust and lime, and patches where the tiles have come off.
#include "b14_lamps.gdshaderinc"

uniform sampler2D colors : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float size = 1.2;
uniform vec3 tint : source_color = vec3(1.0);
uniform float own_uv = 0.0; // Laid along a vault's curve, instead of by where it is.
uniform float bare = 0.86; // Above this the tiles are gone. 1 leaves all of them.

varying vec3 at;
varying vec3 face;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, base, 0.0);
	face = mat3(MODEL_MATRIX) * NORMAL;
	vec3 a = abs(face);
	vec3 along = own_uv > 0.5 ? (abs(face.x) + abs(face.y) > 0.0 && abs(face.z) < 0.02 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)) : a.x > max(a.y, a.z) ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	TANGENT = along;
	BINORMAL = cross(NORMAL, along);
}

void fragment() {
	vec3 a = abs(face);
	vec2 p = own_uv > 0.5 ? UV : a.x > max(a.y, a.z) ? at.zy : a.z > a.y ? at.xy : at.xz;
	vec2 uv = vec2(p.x, -p.y) / size;
	vec3 color = texture(colors, uv).rgb * tint;
	vec3 bump = texture(bumps, uv).xyz;
	float cloud = grain2(p * 0.8 + 40.0) * 0.55 + grain2(p * 2.7 + 11.0) * 0.3 + grain2(p * 9.0) * 0.15;
	float runs = grain2(vec2(p.x * 7.0, p.y * 0.5 + 6.0)) * grain2(vec2(p.x * 1.1 + 3.0, p.y * 0.25));
	float slime = own_uv > 0.5 ? 0.0 : clamp(exp(-(at.y - 0.12) * 3.0) * (0.45 + 1.1 * cloud), 0.0, 1.0);
	color *= mix(1.0, 0.55, smoothstep(0.2, 0.55, runs));
	color = mix(color, vec3(0.012, 0.022, 0.012), slime * 0.9);
	color *= 0.72 + 0.5 * cloud;
	float gone = smoothstep(bare, bare + 0.012, cloud + 0.10 * grain2(floor(p * vec2(6.6, 13.2)) * 7.1)) * step(bare, 0.99);
	color = mix(color, vec3(0.10, 0.095, 0.08) * (0.5 + 0.8 * grain2(p * 24.0)), gone);
	ALBEDO = color;
	ROUGHNESS = mix(mix(0.24, 0.45, cloud), 0.95, gone);
	NORMAL_MAP = mix(bump, vec3(0.5, 0.5, 1.0), gone);
	NORMAL_MAP_DEPTH = 0.8;
}
