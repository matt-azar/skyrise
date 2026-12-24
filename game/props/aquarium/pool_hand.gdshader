shader_type spatial;
// The visitor's hand: lit by the room above the water, by the pool below it.

#include "water.gdshaderinc"
#include "pool_ripples.gdshaderinc"

uniform float curl = 0.0; // Radians each meter past the knuckles. Below 0 lifts the fingers.
uniform vec4 loose = vec4(0.0); // A little more for each finger.
uniform float wetness = 0.0;
uniform float cloth = 0.0;

varying vec3 world;
varying vec3 normal_out;

void vertex() {
	float beyond = UV.x * 0.1;
	if (beyond > 0.0) {
		int which = int(UV.y * 4.0 + 0.5) - 1;
		float bend = curl + loose[clamp(which, 0, 3)];
		bend = abs(bend) < 0.05 ? 0.05 : bend;
		float turn = bend * beyond;
		float c = cos(turn);
		float s = sin(turn);
		VERTEX = vec3(VERTEX.x, VERTEX.y * c - (1.0 - c) / bend, VERTEX.z + beyond - s / bend - VERTEX.y * s);
		NORMAL = vec3(NORMAL.x, NORMAL.y * c + NORMAL.z * s, NORMAL.z * c - NORMAL.y * s);
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 moved = bent(world, CAMERA_POSITION_WORLD, TIME);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world - vec3(moved.x, 0.0, moved.y), 1.0)).xyz;
	normal_out = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 base = COLOR.rgb * COLOR.rgb * 2.0;
	vec3 normal = normalize(normal_out);
	float above = world.y - water_top;
	float under = 1.0 - smoothstep(-0.0015, 0.0015, above);
	// Pool light comes up from below and slides over the skin.
	float up_light = clamp(0.55 - normal.y * 0.45, 0.0, 1.0) * exp(-max(above, 0.0) * 2.2);
	vec3 bounce = light_color * light_power * mix(vec3(0.55, 0.85, 0.8), vec3(1.0), 0.3) * up_light * (0.16 + 0.42 * caustic(world.xz * 1.4 + world.y));
	float line = exp(-abs(above) * 420.0);
	ALBEDO = base * (1.0 - under);
	vec3 soft = vec3(0.30, 0.06, 0.03) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * (1.0 - cloth);
	EMISSION = mix(base * (bounce + 0.13 + soft), underwater(base * 0.95, normal, world, CAMERA_POSITION_WORLD, vec3(0.0)), under)
			+ vec3(0.5, 0.65, 0.62) * line * 0.18;
	float damp = wetness * (1.0 - cloth) * (1.0 - smoothstep(0.04, 0.13, above));
	ROUGHNESS = mix(cloth > 0.5 ? 0.9 : 0.52, 0.12, damp);
	SPECULAR = mix(0.35, 0.6, damp) * (1.0 - under);
}
