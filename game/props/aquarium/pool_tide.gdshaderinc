// The waves of the tide table. PoolTide works them out along its length.

uniform float waves[64];
uniform vec3 tide_from = vec3(0.0); // The west end, in the world: x, still water, z.
uniform vec2 tide_along = vec2(1.0, 0.0);
uniform float tide_long = 3.56;

float tide_height(vec2 at) {
	vec2 away = at - tide_from.xz;
	float along = clamp(dot(away, tide_along) / tide_long, 0.0, 0.9999) * 63.0;
	float across = dot(away, vec2(-tide_along.y, tide_along.x));
	int i = int(along);
	float wave = mix(waves[i], waves[min(i + 1, 63)], fract(along));
	float small = sin(along * 1.9 + across * 17.0 + TIME * 1.7) * sin(across * 11.0 - TIME * 1.1) * 0.0011;
	return tide_from.y + wave + small;
}
