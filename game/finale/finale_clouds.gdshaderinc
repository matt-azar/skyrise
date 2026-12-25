// Cloudy noise read from FinaleNoise.block(), which costs far less than working it out.
// It repeats every 32.

uniform sampler3D noise : repeat_enable, filter_linear;

// Four clouds at once, each from 0 to 1.
vec4 clouds(vec3 p) {
	vec3 f = fract(p);
	return textureLod(noise, (p - f + f * f * (3.0 - 2.0 * f) + 0.5) / 32.0, 0.0);
}
