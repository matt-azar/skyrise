// The way of the water through Dante's tree, from its foot: t from 0 in the pool to 1 in the rock,
// `around` in radians, and `wide` from 0 at the trunk to 1 at the ends of the boughs.
uniform vec3 mouth = vec3(3.8, 15.6, 0.15);

vec3 rising(float t, float around, float wide) {
	float a = around + t * 1.5 * (0.4 + wide) + 0.2 * sin(t * 7.0 + around * 3.0);
	float up = smoothstep(0.0, 0.10, t);
	float k = clamp(t / 0.78, 0.0, 1.0);
	float y = 0.34 + 10.6 * pow(abs(k), 1.12);
	// In from the whole pool, up beside the trunk, then out along each tier of leaves.
	float low = mix(mix(0.5, 2.55, wide), 0.36 + 0.14 * wide, smoothstep(0.34, 1.9, y));
	float tier = fract((y - 3.05) / 1.2);
	float crown = (0.5 + wide * (1.35 + (y - 2.9) * 0.74)) * (0.86 + 0.14 * sin(tier * 6.28));
	float r = mix(low, crown, smoothstep(2.3, 4.6, y));
	vec3 p = vec3(cos(a) * r + 0.24 * sin(y * 0.62), y, sin(a) * r + 0.17 * sin(y * 0.8 + 1.0));
	// Over the crown it gathers, and goes in one stream to the rock.
	float over = clamp((t - 0.62) / 0.38, 0.0, 1.0);
	float e = smoothstep(0.0, 0.62, over);
	vec3 stream = mix(mix(vec3(0.0, 9.4, 0.0), vec3(0.4, 14.2, 0.0), over), mix(vec3(0.4, 14.2, 0.0), mouth + vec3(0.0, 1.2, 0.0), over), over);
	stream += vec3(cos(a * 1.0 + over * 5.0), 0.0, sin(a + over * 5.0)) * (0.05 + 0.20 * wide) * (1.0 - over * 0.5);
	return mix(p, stream, e);
}
