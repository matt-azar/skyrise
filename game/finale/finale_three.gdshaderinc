// A texture laid on from three sides, read only from the sides that show.
#include "finale_detail.gdshaderinc"

// How much each side counts. Those that hardly count are left out, more of them on Low.
vec3 three_sides(vec3 normal) {
	vec3 a = normal * normal;
	vec3 w = max(a * a * abs(normal) - mix(0.075, 0.03, finale_detail), vec3(0.0));
	return w / (w.x + w.y + w.z);
}

// Which sides to read. The answer is the same for all four pixels that a card shades together,
// so that it still knows how far away the texture is. Only for fragment().
bvec3 three_shown(vec3 w) {
	return greaterThan(w + fwidth(w), vec3(0.0));
}

vec3 three(sampler2D from, vec3 p, vec3 w, bvec3 shown) {
	vec3 sum = vec3(0.0);
	if (shown.x) {
		sum += texture(from, p.zy).rgb * w.x;
	}
	if (shown.y) {
		sum += texture(from, p.xz).rgb * w.y;
	}
	if (shown.z) {
		sum += texture(from, p.xy).rgb * w.z;
	}
	return sum;
}

// The way a normal picture bends a surface.
vec3 three_bend(sampler2D from, vec3 p, vec3 w, bvec3 shown) {
	vec3 sum = vec3(0.0);
	if (shown.x) {
		vec2 bump = texture(from, p.zy).xy * 2.0 - 1.0;
		sum += vec3(0.0, bump.y, bump.x) * w.x;
	}
	if (shown.y) {
		vec2 bump = texture(from, p.xz).xy * 2.0 - 1.0;
		sum += vec3(bump.x, 0.0, bump.y) * w.y;
	}
	if (shown.z) {
		vec2 bump = texture(from, p.xy).xy * 2.0 - 1.0;
		sum += vec3(bump.x, bump.y, 0.0) * w.z;
	}
	return sum;
}
