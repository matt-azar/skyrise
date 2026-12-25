shader_type spatial;
// An eye of the hound: a wet black ball with red deep in it.
#include "b12_wet.gdshaderinc"

uniform float awake : hint_range(0.0, 1.0) = 1.0;

varying vec3 at;
varying vec3 facing;
varying vec3 ball;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	ball = normalize(VERTEX);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float middle = distance(normalize(ball), vec3(0.0, 0.05, 1.0));
	float iris = smoothstep(0.62, 0.5, middle) * smoothstep(0.17, 0.24, middle);
	float spokes = 0.6 + 0.4 * sin(atan(ball.y, ball.x) * 23.0 + middle * 9.0);
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 4.0);
	ALBEDO = vec3(0.012, 0.007, 0.006);
	ROUGHNESS = 0.08;
	SPECULAR = 0.8;
	// The glint is where a small light above would be seen in it.
	float glint = pow(max(dot(reflect(-view, n), normalize(vec3(0.35, 0.75, 0.6))), 0.0), 90.0);
	EMISSION = vec3(0.85, 0.075, 0.02) * (iris * spokes * 1.1 + 0.09) * awake + vec3(1.0, 0.85, 0.6) * glint * (0.25 + awake) + b12_air(at, reflect(-view, n)) * (0.08 + edge);
}
