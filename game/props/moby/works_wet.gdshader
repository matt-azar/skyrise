shader_type spatial;
// Wet planks: darker, and shiny enough to hold the lamps.
render_mode blend_mix, shadows_disabled, depth_draw_never;

uniform float wet = 1.0;
uniform float seed = 0.0;

float hash(vec2 at) {
	at = round(at * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	at = fract(at * vec2(123.34, 456.21));
	at += dot(at, at + 45.32);
	return fract(at.x * at.y);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(hash(cell), hash(floor(cell + vec2(1, 0) + 0.5)), part.x), mix(hash(floor(cell + vec2(0, 1) + 0.5)), hash(floor(cell + vec2(1, 1) + 0.5)), part.x), part.y);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float strands = noise(vec2(UV.x * 3.0, UV.y * 34.0) + seed) * 0.35 + noise(UV * 7.0 + seed) * 0.5;
	float edge = 1.0 - length(at) - strands * 0.55;
	ALBEDO = vec3(0.012, 0.010, 0.008);
	ROUGHNESS = 0.12;
	SPECULAR = 0.5;
	ALPHA = smoothstep(0.0, 0.25, edge) * wet * 0.55;
}
