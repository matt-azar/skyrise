// The sun over the bower: "the great sun seemed a flying shuttle". It goes slowly to and fro
// over the leaves, and its spots go with it over everything below.

uniform sampler2D dapple : source_color, filter_linear_mipmap, repeat_enable;

const vec3 SUN_COLOR = vec3(1.0, 0.86, 0.52);

float shuttle() {
	return sin(TIME * 0.085) * 6.0;
}

// How much sun falls on a point. `at` is in the world, `high` its height above the ground.
float sunlight(vec3 at, float high) {
	float sun = shuttle();
	vec2 spot = at.xz + vec2((at.x - sun) * 0.10, 0.22) * high;
	float leaves = texture(dapple, spot * 0.25).r;
	leaves += 0.45 * texture(dapple, spot.yx * 0.43 + vec2(0.3, TIME * 0.006)).r;
	float beam = 0.35 + 0.95 * exp(-pow((at.x - sun) * 0.30, 2.0));
	return leaves * beam;
}
