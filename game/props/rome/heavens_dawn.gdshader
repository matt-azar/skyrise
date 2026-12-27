shader_type spatial;
render_mode cull_disabled;
// A painted cloth that goes from night to morning as the sun on the stick comes up.

uniform vec2 sun = vec2(0.0);
uniform float up = 0.0;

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
	float high = clamp((at.y + 0.75) / 1.5, 0.0, 1.0);
	float near = exp(-length((at.xy - sun) * vec2(0.8, 1.3)) * 1.9) * smoothstep(0.0, 0.5, up);
	vec3 night = mix(vec3(0.16, 0.19, 0.30), vec3(0.06, 0.08, 0.17), high);
	vec3 day = mix(vec3(0.95, 0.58, 0.26), vec3(0.36, 0.47, 0.62), smoothstep(0.1, 0.85, high));
	vec3 paint = mix(night, day, up * 0.75) + vec3(0.8, 0.4, 0.12) * near;
	float lines = smoothstep(0.62, 0.8, value(vec2(at.x * 1.4 + 3.0, at.y * 11.0)));
	paint = mix(paint, vec3(0.42, 0.42, 0.47) + vec3(0.5, 0.22, 0.08) * near, lines * 0.7); // Yon gray lines.
	paint *= 0.88 + 0.2 * value(at.xy * vec2(60.0, 14.0));
	ALBEDO = paint * 0.8;
	EMISSION = paint * (0.05 + 0.2 * up);
	ROUGHNESS = 0.95;
}
