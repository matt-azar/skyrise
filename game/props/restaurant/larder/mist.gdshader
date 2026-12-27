shader_type spatial;
// Cold air that rolls out at the foot of the ice door and lies on the floor.
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;

uniform float strength = 0.5;

float random(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(random(cell), random(floor(cell + vec2(1, 0) + 0.5)), part.x), mix(random(floor(cell + vec2(0, 1) + 0.5)), random(floor(cell + vec2(1, 1) + 0.5)), part.x), part.y);
}

void fragment() {
	// V runs from the door, 0, out into the room, 1.
	vec2 at = vec2(UV.x * 3.0, UV.y * 2.2 - TIME * 0.16);
	float wisps = noise(at + noise(at * 1.7 + TIME * 0.05) * 1.4) * 0.65 + noise(at * 2.7 - vec2(TIME * 0.04, TIME * 0.12)) * 0.35;
	float fade = smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x) * smoothstep(1.0, 0.15, UV.y) * smoothstep(0.0, 0.06, UV.y);
	ALBEDO = vec3(0.78, 0.87, 0.9);
	ALPHA = smoothstep(0.3, 0.9, wisps) * fade * strength;
}
