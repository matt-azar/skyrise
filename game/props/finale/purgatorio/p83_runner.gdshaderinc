// How a runner moves. P83Pack writes INSTANCE_CUSTOM: x is the frame, 0 to 16 through a stride, and from 100 on
// coming to rest; y is how thick they stand out of the wall, 1 for a whole body; z is the light in them.

uniform sampler2D places : filter_nearest, repeat_disable;
uniform sampler2D normals : filter_nearest, repeat_disable;
uniform vec3 low;
uniform vec3 high;
uniform int rows;

const int FRAMES = 16;

vec3 p83_place(int id, int frame) {
	ivec2 at = ivec2(id % 256, id / 256 + frame * rows);
	vec3 big = texelFetch(places, at, 0).rgb;
	vec3 small = texelFetch(places, at + ivec2(256, 0), 0).rgb;
	return low + (high - low) * (big * 65280.0 + small * 255.0) / 65535.0;
}

vec4 p83_normal(int id, int frame) {
	vec4 value = texelFetch(normals, ivec2(id % 256, id / 256 + frame * rows), 0);
	return vec4(value.rgb * 2.0 - 1.0, value.a);
}

void p83_frames(float x, out int one, out int two, out float share) {
	if (x < 99.0) {
		one = int(floor(x)) % FRAMES;
		two = (one + 1) % FRAMES;
		share = fract(x);
	} else {
		int u = int(floor(x - 100.0));
		one = u == 0 ? 0 : FRAMES - 1 + u;
		two = min(FRAMES + u, FRAMES + 11);
		share = fract(x);
	}
}
