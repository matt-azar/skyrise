shader_type spatial;
// Steam or smoke over something hot, on one sheet that turns to the eye.
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec3 tint : source_color = vec3(0.96, 0.93, 0.87);
uniform float strength : hint_range(0.0, 1.0) = 0.5;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(hash(cell), hash(floor(cell + vec2(1, 0) + 0.5)), part.x), mix(hash(floor(cell + vec2(0, 1) + 0.5)), hash(floor(cell + vec2(1, 1) + 0.5)), part.x), part.y);
}

void vertex() {
	vec3 side = normalize(cross(vec3(0, 1, 0), CAMERA_POSITION_WORLD - NODE_POSITION_WORLD));
	vec3 at = NODE_POSITION_WORLD + side * VERTEX.x + vec3(0, VERTEX.y, 0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	vec2 at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	at.x += (noise(vec2(at.y * 3.0 - TIME * 0.6, 2.0)) - 0.5) * 0.9 * at.y;
	float wisps = noise(vec2(at.x * 2.4, at.y * 3.0 - TIME * 0.8)) * noise(vec2(at.x * 5.0 + 4.0, at.y * 4.0 - TIME * 1.2));
	float fade = smoothstep(1.0, 0.1, abs(at.x)) * smoothstep(0.0, 0.25, at.y) * smoothstep(1.0, 0.3, at.y);
	ALBEDO = tint;
	ALPHA = clamp(wisps * fade * strength * 1.7, 0.0, 1.0);
}
