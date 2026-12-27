shader_type spatial;
render_mode cull_disabled;
// A cloud cut from boards and scumbled with a big brush: dark below, silver at the edge.

uniform vec3 low : source_color = vec3(0.21, 0.23, 0.30);
uniform vec3 high : source_color = vec3(0.70, 0.71, 0.75);
uniform float flash = 0.0;

varying vec3 at;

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

void vertex() {
	at = VERTEX;
}

void fragment() {
	float brush = value(at.xy * vec2(5.0, 9.0) + at.z * 7.0) * 0.6 + value(at.xy * vec2(17.0, 40.0)) * 0.4;
	float up = clamp(at.y * 1.15 + 0.5 + (brush - 0.5) * 0.7, 0.0, 1.0);
	ALBEDO = mix(low, high, up * up) * (0.9 + 0.2 * value(at.xy * 160.0));
	ROUGHNESS = 0.95;
	EMISSION = vec3(0.55, 0.65, 0.9) * flash * (0.3 + up);
}
