shader_type spatial;
// Brass in the dry tunnel. From the tunnel it is plain metal. From outside the
// tank it fades with the water in between.
render_mode fog_disabled, shadows_disabled;

#include "water.gdshaderinc"

uniform vec3 color : source_color = vec3(0.78, 0.56, 0.27);

varying vec3 world;
varying vec3 normal_out;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_out = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float water = water_between(CAMERA_POSITION_WORLD, world);
	float seen = exp(-murk * 1.6 * water);
	ALBEDO = color * seen;
	METALLIC = 0.75;
	ROUGHNESS = 0.32;
	// The water lights it from every side, and it mirrors the surface above.
	vec3 normal = normalize(normal_out);
	vec3 back = reflect(normalize(world - CAMERA_POSITION_WORLD), normal);
	vec3 around = mix(water_color, vec3(1.0), 0.35) * light_color * light_power * (0.12 + 0.75 * smoothstep(-0.2, 1.0, back.y));
	EMISSION = veil(color * around, world, CAMERA_POSITION_WORLD, water);
}
