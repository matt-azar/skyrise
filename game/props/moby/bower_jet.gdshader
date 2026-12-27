shader_type spatial;
// Vapor on a sheet that turns to the eye: the smoke of the altar, and the breath of a calf.
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;

uniform float strength = 0.5;
uniform float burst = 0.0; // Added to the flow while someone feeds the fire.
uniform float age = -1.0; // For one breath: 0 as it leaves and 1 when it is gone.
uniform vec3 tint : source_color = vec3(0.86, 0.88, 0.80);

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
	float flow = TIME * (0.30 + burst * 0.5);
	float wide = 0.10 + 0.62 * pow(at.y, 0.8);
	float sway = (noise(vec2(at.y * 2.3 - flow, 3.0)) - 0.5) * at.y * 0.9;
	float x = (at.x + sway) / wide;
	float puffs = noise(vec2(x * 1.8, at.y * 4.5 - flow * 3.0)) * 0.6 + noise(vec2(x * 4.0 + 7.0, at.y * 9.0 - flow * 5.0)) * 0.4;
	float body = smoothstep(1.0, 0.15, abs(x)) * smoothstep(0.0, 0.05, at.y) * smoothstep(1.0, 0.45, at.y);
	float amount = strength + burst;
	if (age >= 0.0) { // One short breath
		body *= smoothstep(age * 3.2 + 0.05, age * 3.2 - 0.25, at.y) * smoothstep(1.0, 0.25, age);
	}
	ALBEDO = tint;
	ALPHA = clamp(smoothstep(0.18, 0.85, puffs) * body * amount, 0.0, 0.85);
}
