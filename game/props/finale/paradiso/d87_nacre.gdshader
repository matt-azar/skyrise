shader_type spatial;
// The veiled women who stand in the wall of the gallery, of the same shell as the wall. The points'
// colors darken their folds.
render_mode unshaded, cull_disabled;
#include "d87_pearl.gdshaderinc"

uniform float bright = 0.0;
uniform float sunk : hint_range(0.0, 1.0) = 0.0; // Going back into the wall. The wall's side of her fades first.
uniform vec3 inner = vec3(0.0, 27.0, 21.75); // The middle of the gallery, on the floor's plan.

varying vec3 p;
varying vec3 at;
varying vec3 facing;
varying vec3 own;

void vertex() {
	own = VERTEX;
	vec3 local = VERTEX;
	at = (MODEL_MATRIX * vec4(local, 1.0)).xyz;
	p = local + MODEL_MATRIX[3].xyz * 0.37;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	vec3 lines = pearl_lines(p * 2.6, (own.y + 0.35 * own.z) * 0.32);
	lines.xy *= 0.55;
	float shade = mix(COLOR.r, 1.0, smoothstep(1.45, 1.55, own.y) * 0.5); // Her face is not lost in the veil.
	float open = mix(0.2, 1.0, shade);
	vec3 color = pearl(p * 2.0, at, n, n, view, open, open * 0.8, lines, 0.5);
	color = mix(color, color * vec3(0.5, 0.58, 0.85), (1.0 - shade) * 0.8);
	color += vec3(0.95, 0.93, 0.87) * bright * COLOR.r * (0.35 + 0.65 * clamp(dot(n, view), 0.0, 1.0));
	ALBEDO = color * mix(1.0, 0.7, sunk);
}
