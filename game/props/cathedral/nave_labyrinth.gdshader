shader_type spatial;
render_mode cull_disabled;
// The pale path of the labyrinth. UV.x is meters from its start, and what has been walked glows.

uniform float walked = 0.0;
uniform float shine = 0.0; // Rises when the middle is reached.
varying vec2 at;

float dice(float n) {
	return fract(sin(n * 91.7) * 4375.5);
}

void vertex() {
	at = UV;
}

void fragment() {
	float slab = floor(at.x / 0.34);
	float joint = smoothstep(0.0, 0.006, min(fract(at.x / 0.34), 1.0 - fract(at.x / 0.34)) * 0.34);
	float worn = 1.0 - 0.10 * smoothstep(0.5, 0.0, abs(at.y - 0.5));
	vec3 stone = vec3(0.66, 0.60, 0.48) * (0.86 + 0.2 * dice(slab)) * worn;
	ALBEDO = stone * mix(0.45, 1.0, joint);
	ROUGHNESS = 0.55 + 0.25 * dice(slab + 7.0);
	float behind = walked - at.x;
	float lit = smoothstep(0.0, 0.5, behind) * mix(0.32, 1.0, smoothstep(5.0, 0.0, behind));
	float edge = smoothstep(0.5, 0.15, abs(at.y - 0.5));
	EMISSION = vec3(1.0, 0.62, 0.26) * joint * edge * (lit * 0.30 + shine * 0.35);
}
