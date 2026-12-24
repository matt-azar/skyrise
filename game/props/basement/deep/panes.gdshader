shader_type spatial;
// Windows forty meters down, with something like a morning behind them.
render_mode unshaded, shadows_disabled;

uniform float dawn = 0.0;
uniform float floor_height = 0.0;
varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float along = world.x;
	if (abs(world.x) > 20.1) {
		along = sign(world.x) * (20.0 + 15.0 - world.z);
	}
	float high = world.y - floor_height;
	float cloud = noise(vec2(along * 0.25 + TIME * 0.03, high * 0.5 - TIME * 0.02)) * 0.6 + noise(vec2(along * 0.8 - TIME * 0.05, high * 1.3)) * 0.4;
	vec3 night = vec3(0.004, 0.010, 0.010) + vec3(0.006, 0.012, 0.012) * cloud;
	vec3 day = mix(vec3(0.62, 0.56, 0.42), vec3(0.42, 0.52, 0.52), smoothstep(0.2, 3.6, high)) * (0.65 + 0.6 * cloud);
	ALBEDO = mix(night, day, dawn * dawn);
}
