shader_type spatial;
// Pale ash and a few sparks that sink through the hall like snow in still air. INSTANCE_CUSTOM: where in the hall (x, y, z from
// 0 to 1), and whether it burns (above 0.86).
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;

uniform vec3 low = vec3(-17.5, 0.0, -4.5);
uniform vec3 size = vec3(35.0, 4.6, 33.0);
uniform float base = -74.0;

varying float strength;
varying float burns;
varying float near_fire;
varying float kind;

void vertex() {
	vec4 q = INSTANCE_CUSTOM;
	burns = step(0.86, q.w);
	kind = q.x * 40.0;
	float speed = mix(0.10, 0.17, fract(q.w * 17.0)) * mix(1.0, 1.7, burns);
	float t = fract(q.y - TIME * speed / size.y);
	vec3 middle = low + vec3(q.x, t, q.z) * size;
	middle.x += sin(TIME * 0.31 + q.y * 40.0) * 0.28 + sin(TIME * 0.83 + q.x * 90.0) * 0.07;
	middle.z += cos(TIME * 0.27 + q.x * 50.0) * 0.28 + sin(TIME * 0.71 + q.z * 70.0) * 0.07;
	near_fire = exp(-max(12.9 - middle.x, 0.0) * 0.3) + exp(-abs(middle.x + 12.9) * 0.6) + exp(-abs(middle.z - 27.2) * 0.6);
	middle.y += base;
	float far = distance(CAMERA_POSITION_WORLD, middle);
	float wide = mix(0.011 + 0.012 * fract(q.w * 53.0), 0.008, burns) * max(1.0, far * 0.09);
	strength = smoothstep(0.0, 0.04, t) * smoothstep(1.0, 0.95, t) * smoothstep(0.5, 1.4, far) / max(1.0, far * 0.055);
	float turn = TIME * (0.4 + fract(q.w * 31.0)) + q.x * 60.0;
	vec2 p = (UV - 0.5) * 2.0 * wide;
	p = vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn)) * vec2(1.0, mix(0.45 + 0.55 * abs(sin(turn * 1.7)), 1.0, burns));
	VERTEX = middle + INV_VIEW_MATRIX[0].xyz * p.x + INV_VIEW_MATRIX[1].xyz * p.y;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p) + mix(0.16 * sin(atan(p.y, p.x) * 2.0 + kind) + 0.13 * sin(atan(p.y, p.x) * 5.0 + kind * 3.0), 0.0, burns);
	vec3 ash = vec3(0.055, 0.045, 0.040) + vec3(0.55, 0.16, 0.035) * min(near_fire, 1.0) * 0.55;
	ALBEDO = mix(ash, vec3(3.0, 0.75, 0.10) * (0.6 + 0.4 * sin(TIME * 5.0 + p.x)), burns);
	ALPHA = smoothstep(0.95, 0.35, r) * strength * mix(0.8, 1.0, burns);
}
