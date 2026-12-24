shader_type spatial;
// Something red hot: dark where it has cooled, with heat that wanders through it.

/// 0 for coals with cool patches, 1 for a heater's even glow.
uniform float even = 0.0;

float hash(vec3 at) {
	return fract(sin(dot(at, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 at) {
	vec3 cell = floor(at);
	vec3 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	float low = mix(mix(hash(cell), hash(cell + vec3(1, 0, 0)), part.x), mix(hash(cell + vec3(0, 1, 0)), hash(cell + vec3(1, 1, 0)), part.x), part.y);
	float high = mix(mix(hash(cell + vec3(0, 0, 1)), hash(cell + vec3(1, 0, 1)), part.x), mix(hash(cell + vec3(0, 1, 1)), hash(cell + vec3(1, 1, 1)), part.x), part.y);
	return mix(low, high, part.z);
}

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float heat = noise(at * 34.0 + vec3(0.0, TIME * 0.25, 0.0)) * 0.6 + noise(at * 90.0 - vec3(TIME * 0.4)) * 0.4;
	heat = mix(smoothstep(0.25, 0.75, heat), 0.8 + 0.2 * heat, even);
	ALBEDO = vec3(0.03, 0.022, 0.02);
	ROUGHNESS = 0.95;
	EMISSION = mix(vec3(0.12, 0.008, 0.0), vec3(0.85, 0.12, 0.004), heat) * (0.35 + 0.65 * heat);
}
