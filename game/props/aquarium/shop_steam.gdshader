shader_type spatial;
// A wisp of steam that always faces the camera.
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(grain(i), grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(i + vec2(0, 1) + 0.5)), grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	vec3 to_camera = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 side = normalize(vec3(to_camera.z, 0.0, -to_camera.x));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(MODEL_MATRIX[3].xyz + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0), 1.0)).xyz;
}

void fragment() {
	vec2 at = UV;
	float rise = TIME * 0.35;
	at.x += (cloud(vec2(at.y * 3.0 + rise * 2.0, 1.0)) - 0.5) * 0.5 * (1.0 - at.y);
	float wisp = cloud(vec2(at.x * 6.0, at.y * 3.0 + rise * 3.0)) * cloud(vec2(at.x * 11.0 + 3.0, at.y * 5.0 + rise * 4.0));
	float edge = smoothstep(0.5, 0.1, abs(at.x - 0.5)) * smoothstep(0.0, 0.35, at.y) * smoothstep(1.0, 0.8, at.y);
	ALBEDO = vec3(0.9, 0.95, 0.95);
	ALPHA = wisp * edge * 0.42;
}
