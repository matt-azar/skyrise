shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
// A dark pool on stone, which shrinks as it is scrubbed.

uniform float amount = 1.0;

float hash(vec2 p) {
	p = round(p * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(hash(floor(i + vec2(0.0, 1.0) + 0.5)), hash(floor(i + vec2(1.0, 1.0) + 0.5)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = length(p * vec2(1.0, 1.1)) + (value(UV * 5.0 + 3.0) - 0.5) * 0.5 + (value(UV * 14.0) - 0.5) * 0.14;
	float run = smoothstep(0.1, 0.05, abs(p.x + 0.25 + 0.05 * sin(p.y * 7.0))) * step(p.y, 0.2); // Where it comes down from the stone.
	float inside = max(smoothstep(0.02, 0.0, edge - 0.72 * amount), run * smoothstep(0.0, 0.3, amount - 0.2));
	float rubbed = mix(0.35 + 0.65 * value(UV * vec2(9.0, 40.0)), 1.0, smoothstep(0.3, 1.0, amount));
	ALBEDO = mix(vec3(0.075, 0.007, 0.008), vec3(0.03, 0.003, 0.004), smoothstep(0.0, 0.5, 0.72 * amount - edge));
	ROUGHNESS = 0.22;
	ALPHA = inside * rubbed * 0.94 * step(0.01, amount);
}
