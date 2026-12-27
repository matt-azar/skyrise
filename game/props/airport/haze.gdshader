shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Smoke hanging in a room, on a few upright sheets that fade when seen close or edge on.

uniform float amount = 1.0;
uniform float seed = 0.0;

float chance(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(chance(i), chance(floor(i + vec2(1, 0) + 0.5)), f.x), mix(chance(floor(i + vec2(0, 1) + 0.5)), chance(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * vec2(2.4, 1.6) + seed;
	float c = cloud(p * 2.0 + vec2(TIME * 0.03, TIME * 0.012)) * 0.6 + cloud(p * 4.3 - vec2(TIME * 0.05, 0.0)) * 0.4;
	float edge = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x) * smoothstep(1.0, 0.45, UV.y);
	float near = smoothstep(0.3, 1.4, -VERTEX.z);
	ALBEDO = vec3(0.62, 0.60, 0.52);
	ALPHA = smoothstep(0.3, 0.85, c) * edge * near * amount * 0.34 * smoothstep(0.1, 0.5, abs(dot(NORMAL, VIEW)));
}
