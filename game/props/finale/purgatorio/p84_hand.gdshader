shader_type spatial;
// The player's own hand over a flame. Light comes red through the edges of the fingers.
#include "p84.gdshaderinc"

uniform float fire = 1.0; // How much of the flame is left under it.
uniform vec3 flame = vec3(0.0); // Where it is, in the world.
uniform int marks = 3; // Lines that an angel's sword has cut, still to be healed.
uniform float healing = 0.0; // The last of them goes.
varying vec3 at;
varying vec3 own;
varying vec3 facing;

void vertex() {
	own = VERTEX;
	VERTEX.z += max(VERTEX.z - 0.08, 0.0) * 2.6; // The arm reaches past the edge of the view.
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 normal = normalize(facing);
	vec3 way = flame - at;
	float far = length(way);
	float lit = clamp(dot(normal, way / far) * 0.75 + 0.25, 0.0, 1.0) / (1.0 + far * far * 60.0);
	vec3 skin = vec3(0.42, 0.27, 0.20) * mix(0.75, 1.1, p84_cloud(own.xz * 90.0)) * mix(0.45, 1.0, COLOR.r);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float edge = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 2.0);
	vec3 light = finale_light(at, normal, COLOR.r, vec2(0.6, 1.0), 0.3);
	vec3 glow = vec3(1.0, 0.16, 0.04) * (edge * 0.55 + (1.0 - COLOR.g) * 0.35) * fire / (1.0 + far * far * 90.0);
	// Seven short lines across the back of the hand. COLOR.b tells where along it a place is.
	vec2 back = (COLOR.ba - 0.5) * 0.4;
	float line = 0.0;
	for (int i = 0; i < marks; i++) {
		float x = (float(i) - 3.0) * 0.0115;
		float d = length(vec2(back.x - x - back.y * 0.12, max(abs(back.y - 0.052) - 0.014, 0.0)));
		line += exp(-pow(d / 0.0016, 2.0)) * (i == marks - 1 ? 1.0 + healing * 3.0 - smoothstep(0.55, 1.0, healing) * 4.0 : 1.0);
	}
	ALBEDO = skin;
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ROUGHNESS = 0.6;
	EMISSION = skin * (light + vec3(1.0, 0.5, 0.18) * lit * fire * 6.0) + glow + vec3(1.0, 0.86, 0.62) * max(line, 0.0) * smoothstep(0.0, 0.5, normal.y) * 1.6;
}
