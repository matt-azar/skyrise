shader_type spatial;
// The sculpted animals of the dark. Vertex color: red is the part (0.5 inside
// the mouth, 1 teeth), green how far it goes with the jaw, or with the fins.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "water.gdshaderinc"
#include "soft_deep_skin.gdshaderinc"

uniform float jaw = 0.0; // Radians it closes.
uniform float flap = 0.0;
uniform float swim = 0.0;

varying vec3 world;
varying vec3 normal_out;
varying vec3 place;

void vertex() {
	place = VERTEX;
	float turn = -jaw * COLOR.g;
	vec3 hinge = vec3(0.0, -0.02, -0.01);
	vec3 p = VERTEX - hinge;
	float c = cos(turn);
	float s = sin(turn);
	VERTEX = hinge + vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
	NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c);
	if (flap > 0.0) {
		VERTEX.y += sin(TIME * 2.3 + VERTEX.z * 14.0) * 0.045 * flap * COLOR.g * COLOR.g;
	}
	float tail = smoothstep(-0.08, -0.3, place.z) * swim;
	VERTEX.x += sin(TIME * 1.9 + place.z * 9.0) * 0.03 * tail;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_out = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 normal = normalize(normal_out);
	if (dot(normal, CAMERA_POSITION_WORLD - world) < 0.0) {
		normal = -normal;
	}
	vec3 q = place * 70.0;
	float here = cloud(q);
	normal = normalize(normal - 0.6 * (vec3(cloud(q + vec3(0.35, 0.0, 0.0)), cloud(q + vec3(0.0, 0.35, 0.0)), cloud(q + vec3(0.0, 0.0, 0.35))) - here));
	vec3 color = skin_color * (0.5 + here * 0.9) * (0.7 + 0.6 * cloud(place * 22.0));
	color = mix(color, skin_color * vec3(0.9, 0.35, 0.3), step(0.2, COLOR.r));
	vec3 shine = deep_shine(normal, world, CAMERA_POSITION_WORLD);
	if (COLOR.r > 0.75) {
		color = vec3(0.7, 0.74, 0.62);
		shine *= 0.5;
	}
	ALBEDO = underwater(color, normal, world, CAMERA_POSITION_WORLD, shine);
}
