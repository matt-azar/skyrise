shader_type spatial;
// A bed of coals. `blast` is how hard the bellows blow.
uniform float blast : hint_range(0.0, 1.0) = 0.0;
varying vec3 at;
varying float up;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 0) + 0.5)), hash(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
			mix(mix(hash(floor(i + vec3(0, 0, 1) + 0.5)), hash(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 1) + 0.5)), hash(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX;
	up = NORMAL.y;
}

void fragment() {
	float middle = 1.0 - smoothstep(0.04, 0.42, length(at.xz * vec2(1.0, 1.5)));
	float wander = noise(at * 26.0 + vec3(0.0, TIME * 0.35, 0.0)) * 0.6 + noise(at * 70.0 - vec3(TIME * 0.6)) * 0.4;
	float deep = 1.0 - smoothstep(-0.3, 0.9, up); // The sides, between the coals, glow most.
	float heat = clamp(middle * (0.62 + 0.9 * blast) + (wander - 0.5) * 0.7 + deep * 0.18 - 0.12, 0.0, 1.0);
	ALBEDO = mix(vec3(0.028, 0.025, 0.024), vec3(0.2, 0.19, 0.18), smoothstep(0.6, 0.9, wander) * (1.0 - middle) * 0.6);
	ROUGHNESS = 0.95;
	vec3 glow = mix(vec3(0.25, 0.012, 0.0), vec3(1.0, 0.17, 0.01), smoothstep(0.1, 0.55, heat));
	glow = mix(glow, vec3(1.0, 0.62, 0.2), smoothstep(0.6, 1.0, heat) * (0.35 + 0.65 * blast));
	EMISSION = glow * heat * (0.75 + 1.6 * blast * middle);
}
