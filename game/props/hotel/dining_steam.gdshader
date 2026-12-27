shader_type spatial;
// Steam over something hot, on a sheet that turns to the eye.
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;

float random(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(random(cell), random(floor(cell + vec2(1, 0) + 0.5)), part.x), mix(random(floor(cell + vec2(0, 1) + 0.5)), random(floor(cell + vec2(1, 1) + 0.5)), part.x), part.y);
}

void vertex() {
	vec3 side = normalize(cross(vec3(0, 1, 0), CAMERA_POSITION_WORLD - NODE_POSITION_WORLD));
	vec3 at = NODE_POSITION_WORLD + side * VERTEX.x + vec3(0, VERTEX.y, 0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	vec2 at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	at.x += (noise(vec2(at.y * 3.0 - TIME * 0.5, 2.0)) - 0.5) * 0.9 * at.y;
	float wisps = noise(vec2(at.x * 3.0, at.y * 3.0 - TIME * 0.7)) * noise(vec2(at.x * 6.0 + 4.0, at.y * 4.0 - TIME * 1.1));
	float fade = smoothstep(1.0, 0.1, abs(at.x)) * smoothstep(0.0, 0.2, at.y) * smoothstep(1.0, 0.35, at.y);
	ALBEDO = vec3(0.95, 0.9, 0.82);
	ALPHA = wisps * fade * 0.55;
}
