shader_type spatial;
render_mode unshaded;
// A wall painted as far hills under the sky, for the plains of Philippi. The ground
// is at `ground`, in meters above the street.

#include "rome_weather.gdshaderinc"

uniform float ground = 132.0;

const float CEILING = 3.75;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float ridge(float along, float size) {
	return (value(vec2(along * 0.22, size)) * 0.7 + value(vec2(along * 0.9, size * 3.0)) * 0.22 + value(vec2(along * 3.6, size)) * 0.08) * size;
}

void fragment() {
	float up = world.y - ground;
	float along = world.x + world.z * 1.3;
	float height = max(up - 1.0, 0.02);
	vec3 color = sky(vec2(along * 0.6, 9.0 / height)) * smoothstep(0.2, 2.2, height);
	color += mix(vec3(0.20, 0.13, 0.12), vec3(0.05, 0.06, 0.10), smoothstep(0.0, 1.5, height)) * (1.0 - storm * 0.4);
	// Above the hills the wall shows the ceiling's sky, as if it went on behind the wall.
	vec3 ray = world - CAMERA_POSITION_WORLD;
	float reach = (ground + CEILING - CAMERA_POSITION_WORLD.y) / max(ray.y, 0.001);
	vec3 beyond = ceiling(CAMERA_POSITION_WORLD.xz + ray.xz * clamp(reach, 1.0, 1000.0));
	vec2 edge = vec2(19.6, 14.6) - abs(world.xz);
	bool inside_building = min(edge.x, edge.y) > 0.0;
	color = mix(color, beyond, inside_building ? smoothstep(1.0, 2.4, up) : smoothstep(2.4, 3.7, up));
	float far = 1.05 + ridge(along, 1.1);
	float near = 0.75 + ridge(along + 40.0, 0.75);
	color = mix(color, vec3(0.055, 0.062, 0.085), smoothstep(far + 0.015, far - 0.015, up));
	color = mix(color, vec3(0.032, 0.034, 0.040), smoothstep(near + 0.01, near - 0.01, up));
	// The other army's fires.
	vec2 cell = vec2(floor(along * 2.4), floor(up * 9.0));
	vec2 inside = fract(vec2(along * 2.4, up * 9.0)) - 0.5;
	float fire = step(0.9, hash(cell)) * step(up, near - 0.12) * step(0.45, up) * smoothstep(0.16, 0.0, length(inside * vec2(1.0, 0.27)));
	color += fire * vec3(1.6, 0.7, 0.22) * (0.75 + 0.25 * sin(TIME * 5.0 + hash(cell) * 40.0));
	ALBEDO = color + vec3(0.1, 0.11, 0.14) * flash * 0.5;
}
