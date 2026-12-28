shader_type spatial;
// The giant: dark skin under rime, whitest where snow can lie, with ice in the hollows. The points' colors say how
// open a place is.
#include "b18_frost.gdshaderinc"

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 skin : source_color = vec3(0.42, 0.50, 0.56);

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	float open = clamp(COLOR.r, 0.0, 1.0);
	vec3 n = normalize(facing + vec3(0.00001));
	vec3 w = sides(n);
	vec4 fine = three(frost, at / 1.7, w);
	vec4 wide = three(frost, at / 9.0 + 0.2, w);
	vec3 veins = three(cracks, at / 4.2, w).rgb;
	vec3 bent = bent_by(bumps, at / 2.4, w, n, 0.22);
	bent = bent_by(bumps, at / 0.55, w, bent, 0.12);
	float gray = dot(three(stone, at / 2.6, w).rgb, vec3(0.333));
	vec3 color = skin * (0.35 + gray * 1.1);
	float side = abs(n.x) > abs(n.z) ? at.z : at.x;
	float runs = texture(frost, vec2(side / 1.5, at.y / 14.0)).b * (1.0 - w.y);
	float height = at.y - ICE;
	float up = smoothstep(0.30, 0.80, n.y + (fine.r - 0.45) * 0.35);
	float low = exp(-max(height, 0.0) / 1.1);
	float white = clamp(up * 0.95 + low * 0.7 + smoothstep(0.50, 0.72, wide.b + runs * 0.35 - 0.1) * 0.5, 0.0, 1.0) * (0.6 + 0.4 * fine.r + 0.2 * up);
	float hollow = 1.0 - smoothstep(0.15, 0.62, open);
	color = mix(color, vec3(0.10, 0.24, 0.33), hollow * 0.8);
	color = mix(color, vec3(0.40, 0.60, 0.70), clamp(veins.r * 0.35 + veins.g * 0.15, 0.0, 0.5) * (1.0 - white));
	color = mix(color, vec3(0.70, 0.80, 0.88), clamp(white, 0.0, 1.0) * 0.9);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float rim = pow(1.0 - clamp(dot(bent, view), 0.0, 1.0), 4.0);
	ALBEDO = color * mix(0.55, 1.0, open);
	EMISSION = (vec3(0.02, 0.06, 0.09) * hollow + vec3(0.05, 0.09, 0.12) * rim * open) * 0.6;
	ROUGHNESS = mix(0.42 + 0.3 * gray, 0.9, white);
	SPECULAR = 0.5;
	AO = open;
	AO_LIGHT_AFFECT = 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
}
