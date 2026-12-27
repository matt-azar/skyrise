shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Fog that creeps out from the pot along the floor.

uniform float amount = 0.0; // How far it has crept.
uniform float layer = 0.0;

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
	VERTEX.y += sin(TIME * 0.5 + VERTEX.x * 1.3 + layer) * 0.02;
}

void fragment() {
	float far = length(at.xz) / 4.5;
	vec2 way = normalize(at.xz + 0.001);
	float n = value(at.xz * 1.1 - way * TIME * 0.12 + layer * 3.0) * 0.6 + value(at.xz * 2.7 - way * TIME * 0.2 + layer) * 0.4;
	float a = smoothstep(amount, amount * 0.35, far + (n - 0.5) * 0.5) * smoothstep(0.28, 0.72, n) * amount;
	ALBEDO = vec3(0.34, 0.34, 0.37);
	ALPHA = a * 0.5 * smoothstep(0.3, 1.2, -VERTEX.z);
}
