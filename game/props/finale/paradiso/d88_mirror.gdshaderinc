// What the shaders of Mercury share. The pond is a true mirror: everything in the hall stands a second
// time upside down below the water, and each shader turns such a copy back before it works out its light.

uniform float water = 0.0; // The height of the pond, in the world.

const float D88_RADIUS = 28.75; // Of the sphere that the dome is a part of. Its middle lies on the pond.

bool d88_is_copy(mat4 model) {
	return determinant(mat3(model)) < 0.0;
}

vec3 d88_upright(vec3 at, bool copy) {
	return copy ? vec3(at.x, 2.0 * water - at.y, at.z) : at;
}

// A line at distance d, w wide on each side, where a dot of the picture is px wide. It fades rather than flickers.
float d88_line(float d, float w, float px) {
	return clamp(w / max(px, 0.0001) * 1.6, 0.0, 1.0) * smoothstep(w + px, w - px * 0.3, abs(d));
}

vec3 d88_chance(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

// The dome without its detail, for what mirrors it. `way` is a direction.
vec3 d88_around(vec3 way) {
	float up = way.y;
	vec3 high = mix(vec3(0.62, 0.62, 0.60), vec3(0.06, 0.10, 0.28), smoothstep(0.34, 0.72, up));
	high += vec3(1.5, 1.4, 1.2) * smoothstep(0.93, 0.995, up);
	vec3 drum = mix(vec3(0.035, 0.05, 0.13), vec3(0.16, 0.15, 0.14), smoothstep(0.12, 0.30, up));
	vec3 low = mix(vec3(0.03, 0.05, 0.14), vec3(0.34, 0.35, 0.38), smoothstep(-0.7, -0.38, up) * smoothstep(-0.2, -0.34, up));
	return mix(mix(low, drum, smoothstep(-0.16, 0.02, up)), high, smoothstep(0.26, 0.36, up));
}
