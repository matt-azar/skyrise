shader_type spatial;
// Loose and standing ice: the ribs, broken slabs, icicles. The red of the points' colors says how open a place is,
// and the blue how thin the ice is there. Light goes through what is thin.
#include "b18_frost.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.06, 0.15, 0.21);
uniform vec3 thin : source_color = vec3(0.52, 0.71, 0.80);
uniform float snow = 0.7;
uniform float glow = 0.10;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec4 seen = clamp(COLOR, 0.0, 1.0);
	vec3 n = normalize(facing + vec3(0.00001));
	vec3 w = sides(n);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 bent = bent_by(bumps, at / 2.2, w, n, 0.55);
	vec3 inside = refract(-view, bent, 1.0 / 1.31);
	vec3 veins = three(cracks, at / 3.0, w).rgb;
	vec3 under = three(cracks, (at + inside * 0.35) / 2.3 + 0.3, w).rgb;
	vec4 fine = three(frost, at / 2.0, w);
	float rim = pow(1.0 - clamp(dot(bent, view), 0.0, 1.0), 3.0);
	float light = clamp(seen.b * 0.75 + under.b * 0.35 + rim * 0.35, 0.0, 1.0);
	vec3 color = mix(deep, thin, light * light);
	color = mix(color, vec3(0.60, 0.80, 0.90), clamp(veins.r * 0.35 + under.r * 0.30 + fine.g * 0.3, 0.0, 0.8));
	float white = smoothstep(0.35, 0.8, n.y + (fine.r - 0.45) * 0.5 + (three(frost, at / 7.0, w).b - 0.5) * 0.6) * snow;
	color = mix(color, vec3(0.70, 0.80, 0.88), white);
	ALBEDO = color * mix(0.5, 1.0, seen.r);
	EMISSION = mix(deep, thin, light) * glow * seen.r * (1.0 - white * 0.7) * (0.35 + light);
	ROUGHNESS = mix(0.16, 0.85, white);
	SPECULAR = 0.5;
	AO = seen.r;
	AO_LIGHT_AFFECT = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
}
