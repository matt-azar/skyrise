shader_type spatial;
// The edges of the slabs that hold, faint as embers, seen with the eyes shut and near the player. Each step sends
// a ring over them.
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled, cull_disabled;

uniform float shut = 0.0;
uniform vec3 step_at = vec3(0.0);
uniform float step_age = 9.0;

varying vec3 at;

float grain(vec3 p) {
	return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.55);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float far = distance(at.xz, CAMERA_POSITION_WORLD.xz);
	vec3 cell = floor(at * 7.0);
	float live = 0.35 + 0.65 * (0.5 + 0.5 * sin(TIME * (0.8 + 2.0 * grain(cell)) + grain(cell + 3.0) * 6.28));
	float ring = exp(-pow(abs((distance(at, step_at) - step_age * 4.2) * 2.4), 2.0)) * exp(-step_age * 1.5);
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float light = (0.16 * live + 1.1 * ring) * exp(-far * 0.24) * across * across;
	ALBEDO = mix(vec3(0.95, 0.20, 0.05), vec3(1.0, 0.55, 0.2), ring) * light * 2.0;
	ALPHA = shut;
}
