shader_type spatial;
// The sun catching a crystal: a speck that comes and goes as one walks, seen from too far away to see the rock.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

varying float shown;

void vertex() {
	vec3 center = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 to_eye = CAMERA_POSITION_WORLD - center;
	float away = length(to_eye);
	vec2 turn = vec2(atan(to_eye.x, to_eye.z) * 41.0, away * 1.7);
	float flash = pow(0.5 + 0.5 * sin(turn.x + sin(turn.y) + TIME * 0.9), 6.0);
	shown = smoothstep(7.0, 14.0, away) * (1.0 - smoothstep(75.0, 95.0, away)) * (0.12 + flash);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 at = center + normalize(to_eye) * 0.3 + (right * VERTEX.x + up * VERTEX.y) * (0.1 + away * 0.014);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float core = exp(-dot(q, q) * 60.0);
	float rays = exp(-abs(q.x) * 42.0) * exp(-abs(q.y) * 5.0) + exp(-abs(q.y) * 42.0) * exp(-abs(q.x) * 5.0);
	ALBEDO = vec3(1.0, 0.96, 0.86) * (core * 1.4 + rays * 0.6) * shown * (1.0 - smoothstep(0.7, 1.0, length(q)));
}
