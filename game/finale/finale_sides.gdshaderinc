// A texture laid on from three sides, where a shader works out by itself how much each side counts.
// Only for fragment().
#include "finale_detail.gdshaderinc"

// They sum up to 1. A side that hardly counts is left out, on Low sooner.
vec3 sides_that_count(vec3 w) {
	w /= w.x + w.y + w.z;
	w = max(w - mix(0.12, 0.025, finale_detail), vec3(0.0));
	return w / (w.x + w.y + w.z);
}

// Which sides to read. The answer is the same for all four pixels that a card shades together,
// so that it still knows how far away the texture is. Work it out before any `if` that not every pixel takes.
bvec3 sides_shown(vec3 w) {
	return greaterThan(w + fwidth(w), vec3(0.0));
}

vec3 three_of(sampler2D from, vec3 p, vec3 w, bvec3 shown) {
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

vec3 three(sampler2D from, vec3 p, vec3 w) {
	return three_of(from, p, w, sides_shown(w));
}

// The way a normal picture bends the surface.
vec3 three_bump_of(sampler2D from, vec3 p, vec3 w, bvec3 shown) {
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

vec3 three_bump(sampler2D from, vec3 p, vec3 w) {
	return three_bump_of(from, p, w, sides_shown(w));
}
