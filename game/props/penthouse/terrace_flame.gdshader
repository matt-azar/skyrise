shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// One tongue of flame on a card that turns to the eye but stays upright.

uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float smooth_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	vec3 look = normalize(vec3(INV_VIEW_MATRIX[3].x - MODEL_MATRIX[3].x, 0.0001, INV_VIEW_MATRIX[3].z - MODEL_MATRIX[3].z));
	vec3 side = normalize(cross(vec3(0, 1, 0), look));
	float size = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * size, 0), vec4(0, size, 0, 0), vec4(look * size, 0), MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float time = TIME * 1.7 + seed * 13.0;
	p.x += (smooth_noise(vec2(p.y * 2.5 - time * 1.6, seed * 7.0)) - 0.5) * p.y * 1.1;
	float lick = smooth_noise(vec2(p.x * 3.0 + seed, p.y * 3.0 - time * 2.4)) * 0.6 + smooth_noise(vec2(p.x * 7.0, p.y * 6.0 - time * 4.0)) * 0.3;
	float body = 1.0 - abs(p.x) / max(0.62 * (1.0 - pow(p.y, 1.4)) * smoothstep(-0.05, 0.14, p.y), 0.001);
	float heat = clamp(body * 1.1 + lick * 0.9 - p.y * 0.75 - 0.35 - (1.0 - strength) * 1.4, 0.0, 1.0);
	ALBEDO = mix(vec3(0.9, 0.16, 0.02), vec3(1.0, 0.72, 0.3), smoothstep(0.15, 0.85, heat)) * heat * 2.2;
	ALPHA = smoothstep(0.0, 0.25, heat);
}
