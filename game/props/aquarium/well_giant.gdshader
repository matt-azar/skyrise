shader_type spatial;
// Something long that swims past the bell. The mesh is straight, with its head at
// z 0 and its tail far along +z. This bends it along a circle, or a line, that
// passes through the node's origin going toward -z.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "well_water.gdshaderinc"

uniform float head = -20.0; // How far the head has come. 0 is the origin.
uniform float turn = 0.0; // 1 over the radius of its path.
uniform float beat = 0.0; // Where it is in its stroke.
uniform float catch_light = 0.0; // The lamp in its eye.
uniform float fullness = 1.0;

varying vec3 world;
varying vec3 normal_out;
varying vec3 rest;

vec3 path(float along, out vec3 side) {
	float angle = along * turn;
	side = vec3(cos(angle), 0.0, sin(angle));
	if (abs(turn) < 0.001) {
		return vec3(0.0, 0.0, -along);
	}
	return vec3((1.0 - cos(angle)) / turn, 0.0, -sin(angle) / turn);
}

void vertex() {
	rest = VERTEX;
	float back = VERTEX.z;
	vec3 side;
	vec3 spine = path(head - back, side);
	float loose = pow(clamp(back / 34.0, 0.0, 1.0), 1.6);
	float phase = back * 0.24 - beat;
	spine += side * sin(phase) * loose * 1.5;
	spine.y += cos(phase * 0.6) * loose * 0.5;
	vec3 ahead = normalize(cross(vec3(0.0, 1.0, 0.0), side));
	vec3 p = spine + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	vec3 n = side * NORMAL.x + vec3(0.0, NORMAL.y, 0.0) + ahead * NORMAL.z;
	world = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	normal_out = normalize(mat3(MODEL_MATRIX) * n);
	VERTEX = p;
}

void fragment() {
	vec3 normal = normalize(normal_out);
	vec3 shine = vec3(0.0);
	vec3 color;
	if (COLOR.a < 0.5) {
		// The eye. COLOR.r runs from 0 in the middle to 1 at the lid.
		float r = COLOR.r;
		float iris = smoothstep(0.42, 0.5, r) * smoothstep(0.86, 0.78, r);
		float lines = 0.7 + 0.3 * sin(COLOR.g * 6.2831 * 23.0);
		color = mix(vec3(0.006), vec3(0.2, 0.17, 0.07) * lines, iris);
		color = mix(color, vec3(0.02, 0.024, 0.024), smoothstep(0.84, 0.92, r));
		shine = vec3(0.55, 0.85, 0.6) * catch_light * (1.0 - smoothstep(0.3, 0.5, r)) * 1.6 + vec3(0.4, 0.36, 0.16) * iris * catch_light * 0.5;
		shine += lamp_color * lamp_gloss(normal, world, CAMERA_POSITION_WORLD, 220.0) * 1.2;
	} else {
		vec3 p = vec3(rest.x, rest.y, rest.z * 0.55);
		// The pattern slides over it slowly, not quite with the animal.
		vec3 slow = p + vec3(0.0, 0.0, TIME * 0.045);
		float patches = well_cloud(slow * 0.8) * 0.6 + well_cloud(slow * 2.1 + 7.0) * 0.4;
		float pores = well_cloud(rest * vec3(11.0, 11.0, 5.0));
		float folds = abs(sin(rest.y * 5.2 + well_cloud(p * 0.7) * 5.0));
		float belly = smoothstep(0.3, -0.75, rest.y / 2.3);
		color = mix(vec3(0.055, 0.075, 0.078), vec3(0.17, 0.2, 0.185), smoothstep(0.42, 0.72, patches));
		color = mix(color, vec3(0.3, 0.31, 0.27), belly * 0.65);
		color *= 0.65 + 0.5 * pores;
		color *= mix(1.0, smoothstep(0.0, 0.22, folds) * 0.4 + 0.6, smoothstep(0.1, -0.5, rest.y));
		// Old scars, in long thin rakes.
		float rake = abs(rest.y * 0.8 + rest.z * 0.22 + sin(rest.z * 0.5) * 0.7 - floor(rest.z * 0.13) * 1.1);
		float scar = smoothstep(0.035, 0.0, abs(fract(rake * 2.3) - 0.5) * 0.44) * step(0.62, well_cloud(vec3(rest.z * 0.35, rest.y * 0.5, rest.x)));
		color = mix(color, vec3(0.42, 0.42, 0.37), scar * 0.55);
		float crust = smoothstep(0.7, 0.85, well_cloud(rest * 5.0)) * smoothstep(0.55, 0.7, well_cloud(rest * 0.7 + 20.0));
		color = mix(color, vec3(0.33, 0.34, 0.3), crust * 0.8);
		normal = normalize(normal + (vec3(pores, well_cloud(rest * 9.0 + 40.0), patches) - 0.5) * 0.35);
		shine = lamp_color * lamp_gloss(normal, world, CAMERA_POSITION_WORLD, 14.0) * 0.05;
		color *= COLOR.r;
	}
	ALBEDO = well_water(color, normal, world, CAMERA_POSITION_WORLD, shine) * fullness;
}
