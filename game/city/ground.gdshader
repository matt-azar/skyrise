shader_type spatial;
// Streets. UV is meters across from the middle and meters along. UV2.x is half
// the street's width. COLOR.r is 1 for avenues.

varying vec3 world;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float patches = noise(world.xz * 0.35) * 0.5 + noise(world.xz * 2.5) * 0.3 + noise(world.xz * 14.0) * 0.2;
	vec3 color = vec3(0.045, 0.046, 0.05) * (0.7 + 0.7 * patches);
	float across = UV.x / 3.3;
	float w = max(fwidth(UV.x), 0.001);
	float line = 1.0 - smoothstep(0.06, 0.06 + w, abs(fract(across + 0.5) - 0.5) * 3.3);
	line *= step(0.4, fract(UV.y / 12.0)) * step(abs(UV.x), UV2.x - 2.0);
	color = mix(color, vec3(0.42), line * 0.6 / (1.0 + w * 6.0));
	ALBEDO = color;
	ROUGHNESS = mix(0.9, 0.45, smoothstep(0.45, 0.7, patches));
	// Pools under the street lamps, which stand every 32 m on alternate sides.
	float side = mod(floor(UV.y / 32.0), 2.0) * 2.0 - 1.0;
	vec2 lamp = vec2(UV.x - side * (UV2.x - 0.5), (fract(UV.y / 32.0) - 0.5) * 32.0);
	EMISSION = vec3(1.0, 0.64, 0.34) * (0.05 * exp(-dot(lamp, lamp) / 70.0) + 0.004);
}
