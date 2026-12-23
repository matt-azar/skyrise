shader_type spatial;
// The octopus's head and mantle.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "water.gdshaderinc"
#include "soft_skin.gdshaderinc"

uniform float breath = 0.0;

varying vec3 world;
varying vec3 normal_out;
varying vec3 place;

void vertex() {
	place = VERTEX;
	float mantle = smoothstep(-0.12, -0.3, VERTEX.z);
	float gills = smoothstep(0.09, 0.0, length(vec2(abs(VERTEX.x) - 0.12, VERTEX.z + 0.16)));
	VERTEX += NORMAL * (mantle * 0.016 * breath - gills * 0.014 * breath);
	// Points rise all over, tallest on top.
	float raised = pow(cloud(place * 42.0), 2.0) + 0.6 * cloud(place * 17.0) - 0.45;
	float eye = smoothstep(0.03, 0.07, length(vec3(abs(place.x) - 0.12, place.y - 0.187, place.z - 0.002)));
	VERTEX += NORMAL * raised * 0.028 * bumps * eye;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_out = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 to_camera = normalize(CAMERA_POSITION_WORLD - world);
	vec3 normal = normalize(normal_out);
	// Fine wrinkles, without a picture.
	vec3 q = place * 60.0;
	float here = cloud(q);
	normal = normalize(normal - 0.55 * (vec3(cloud(q + vec3(0.35, 0.0, 0.0)), cloud(q + vec3(0.0, 0.35, 0.0)), cloud(q + vec3(0.0, 0.0, 0.35))) - here));
	vec3 color = skin(place, world, smoothstep(0.02, -0.03, place.y) * 0.8);
	color *= 0.72 + 0.4 * here;
	float socket = length(vec3(abs(place.x) - 0.122, place.y - 0.187, place.z - 0.002));
	color *= mix(0.45, 1.0, smoothstep(0.036, 0.05, socket));
	float rim = pow(1.0 - max(dot(normal, to_camera), 0.0), 3.0);
	float gloss = pow(max(dot(normal, normalize(to_camera + vec3(0.2, 1.0, 0.1))), 0.0), 40.0);
	color = color * (1.0 + 0.55 * max(dot(normal, to_camera), 0.0));
	ALBEDO = underwater(color, normal, world, CAMERA_POSITION_WORLD,
			light_color * light_power * (rim * color * 0.45 + gloss * 0.1 * (1.0 - camo * 0.8)));
}
