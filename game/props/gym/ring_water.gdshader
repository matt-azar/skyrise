shader_type spatial;
render_mode blend_mix, cull_disabled;
// A thin sheet of water sliding down the stones.

uniform float flow = 1.0;
uniform float speed = 0.5;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float around = atan(place.x, place.z) * 5.0;
	float streak = noise(vec2(around, place.y * 14.0 + TIME * speed * 9.0)) * noise(vec2(around * 2.3, place.y * 5.0 + TIME * speed * 6.0));
	ALBEDO = vec3(0.78, 0.9, 0.97);
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
	ALPHA = flow * (0.14 + 0.55 * smoothstep(0.16, 0.5, streak));
}
