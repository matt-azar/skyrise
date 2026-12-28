shader_type spatial;
// The lobby's own marble, wood and brass, under frost and a skin of ice.
#include "b18_frost.gdshaderinc"

uniform sampler2D base : source_color, repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
uniform vec3 tint : source_color = vec3(1.0);
uniform float meters = 2.8;
uniform float roughness : hint_range(0.0, 1.0) = 0.5;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float rime = 0.5; // How much of it is white.
uniform bool blank = false; // Without a picture.

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 n = normalize(facing + vec3(0.00001));
	vec3 w = sides(n);
	vec3 color = tint;
	if (!blank) {
		color *= three(base, at / meters, w).rgb;
	}
	vec4 fine = three(frost, at / 2.6, w);
	vec4 wide = three(frost, at.zxy / 11.0 + 0.3, w.zxy);
	vec4 veins = three(cracks, at / 3.4, w);
	// Water ran down here before it froze.
	float side = abs(n.x) > abs(n.z) ? at.z : at.x;
	float runs = texture(frost, vec2(side / 2.2, at.y / 26.0)).b * (1.0 - w.y);
	float low = exp(-max(at.y - ICE, 0.0) / 0.9);
	float up = smoothstep(0.35, 0.85, n.y);
	float white = rime * 0.95 + (wide.b - 0.5) * 0.9 + (runs - 0.5) * 0.75 + low * 0.55 + up * 0.75;
	white = smoothstep(0.42, 0.98, white + (fine.r - 0.4) * 0.35);
	float glaze = smoothstep(0.45, 0.75, runs + wide.b * 0.3) * (1.0 - white);
	color = mix(vec3(dot(color, vec3(0.3, 0.55, 0.15))), color, 0.45) * vec3(0.72, 0.86, 1.0);
	color = mix(color, vec3(0.30, 0.48, 0.58), glaze * 0.35);
	color = mix(color, vec3(0.66, 0.77, 0.86) * (0.85 + 0.3 * fine.r), white * 0.93);
	color += vec3(0.16, 0.22, 0.26) * veins.b * glaze;
	ALBEDO = clamp(color, 0.0, 1.0);
	METALLIC = metal * (1.0 - white) * (1.0 - glaze * 0.7);
	ROUGHNESS = mix(mix(roughness, 0.12, glaze), 0.88, white);
	SPECULAR = 0.5 - 0.25 * white;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent_by(bumps, at / 1.9, w, n, 0.12 + 0.35 * white + 0.35 * glaze), 0.0)).xyz);
}
