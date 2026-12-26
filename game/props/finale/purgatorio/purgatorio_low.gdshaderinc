// Savings for the stone of Purgatorio's terraces on Low. High and Medium never come here.
#include "res://game/finale/finale_detail.gdshaderinc"

bool purgatorio_is_low() {
	return finale_detail < 0.25;
}

// A wide, soft copy of a texture that only gives a slow noise: laid on once, askew, so that it stretches on no side
// more than twice as much as on another. three() would read it up to three times.
vec3 askew(sampler2D from, vec3 p) {
	return texture(from, vec2(p.x + p.y * 0.55, p.z - p.y * 0.55)).rgb;
}
