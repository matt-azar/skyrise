shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Bits of evening air that stream past, so that speed can be seen.

uniform vec3 middle = vec3(0.0);
uniform vec3 speed = vec3(0.0);

varying float light;

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

void vertex() {
	float id = float(INSTANCE_ID);
	const float BOX = 70.0;
	vec3 home = vec3(hash(id * 1.7), hash(id * 3.1 + 2.0), hash(id * 5.3 + 4.0)) * BOX;
	vec3 at = mod(home - middle, BOX) - BOX * 0.5;
	float fast = length(speed);
	vec3 along = fast > 0.1 ? speed / fast : vec3(0.0, 0.0, 1.0);
	vec3 view = normalize(at);
	vec3 side = normalize(cross(along, view) + vec3(1e-4));
	float far = length(at);
	float wide = 0.012 + far * 0.0007;
	vec3 point = middle + at + side * VERTEX.x * wide * 2.0 + along * VERTEX.y * (0.04 + fast * 0.022);
	light = smoothstep(9.0, 80.0, fast) * smoothstep(35.0, 22.0, far) * smoothstep(7.0, 11.0, far);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(point, 1.0)).xyz;
}

void fragment() {
	ALBEDO = vec3(0.62, 0.66, 0.85) * light * 0.16 * (1.0 - abs(UV.y * 2.0 - 1.0));
}
