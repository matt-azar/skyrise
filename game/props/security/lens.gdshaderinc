// Looks around inside a wide still, as a camera that turns would.

const float TALL = 0.76733; // tan(75 / 2), as Cctv.FIELD.
const float SHAPE = 1.6;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Where on the still a point of the screen looks. `turn` is right and down in
// radians, and `tall` the tangent of half the view's height.
vec2 lens(vec2 uv, vec2 turn, float tall) {
	vec3 way = vec3((uv.x * 2.0 - 1.0) * tall * SHAPE, (1.0 - uv.y * 2.0) * tall, -1.0);
	float s = sin(-turn.y);
	float c = cos(turn.y);
	way = vec3(way.x, way.y * c - way.z * s, way.y * s + way.z * c);
	s = sin(-turn.x);
	c = cos(turn.x);
	way = vec3(way.x * c + way.z * s, way.y, -way.x * s + way.z * c);
	vec2 at = way.xy / max(-way.z, 0.05);
	return vec2(at.x / (TALL * SHAPE), -at.y / TALL) * 0.5 + 0.5;
}
