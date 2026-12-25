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
	vec3 high = mix(vec3(0.34, 0.40, 0.50), vec3(0.055, 0.095, 0.24), smoothstep(0.2, 0.8, up));
	high += vec3(0.95, 0.93, 0.85) * smoothstep(0.955, 0.995, up);
	vec3 low = mix(vec3(0.05, 0.075, 0.15), vec3(0.10, 0.12, 0.16), smoothstep(-1.0, 0.0, up));
	return mix(low, high, smoothstep(-0.12, 0.22, up));
}
