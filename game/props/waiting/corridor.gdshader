shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://game/props/waiting/corridor.gdshaderinc"

// 0 floor, 1 ceiling, 2 wall, 3 plain paint, 4 glass, 5 the far end, 6 printed wood, 7 metal
uniform int part = 0;
uniform vec3 tint : source_color = vec3(1.0);
varying vec3 at;
varying vec3 facing;
varying vec3 own;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at.y -= base_y;
	own = VERTEX;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec3 far_end(vec3 eye, vec3 way) {
	vec3 goal = vec3(0.0, way.y > 0.0 ? HIGH : 0.0, way.z > 0.0 ? SOUTH : NORTH);
	float up = abs(way.y) > 0.00001 ? (goal.y - eye.y) / way.y : 1e9;
	float side = abs(way.z) > 0.00001 ? (goal.z - eye.z) / way.z : 1e9;
	float reach = min(min(up, side), 400.0);
	vec3 p = eye + way * reach;
	float dim = fade(abs(p.x - eye.x));
	if (up < side) {
		if (way.y > 0.0) {
			return panel(p.xz) > 0.5 ? vec3(3.2, 3.0, 2.5) * mix(dim, 1.0, 0.12) : textureLod(ceiling_picture, p.xz / 1.2, 3.0).rgb * light_at(p, vec3(0.0, -1.0, 0.0)) * dim;
		}
		return textureLod(floor_picture, p.xz / 1.2, 3.0).rgb * light_at(p, vec3(0.0, 1.0, 0.0)) * dim;
	}
	vec3 n = vec3(0.0, 0.0, way.z > 0.0 ? -1.0 : 1.0);
	float x = mod(p.x - X0, BAY) - BAY * 0.5;
	if (abs(x) < 0.55 && p.y < 2.16) {
		if (abs(x) < 0.33 && p.y > 1.08 && p.y < 1.96) {
			int bay = int(floor((p.x - X0) / BAY)) + shift;
			return glass_color(door_kind(bay, way.z > 0.0 ? 0 : 1), vec2(0.5 + (way.z > 0.0 ? -x : x) / 0.66, (p.y - 1.08) / 0.88)) * dim;
		}
		return (abs(x) < 0.475 && p.y < 2.1 ? vec3(0.155, 0.085, 0.042) : vec3(0.24, 0.23, 0.19)) * light_at(p, n) * dim;
	}
	return wall_color(p) * light_at(p, n) * dim;
}

void fragment() {
	vec3 n = normalize(facing);
	if (dot(n, CAMERA_POSITION_WORLD - vec3(0.0, base_y, 0.0) - at) < 0.0) {
		n = -n;
	}
	float dim = fade(abs(at.x - CAMERA_POSITION_WORLD.x));
	vec3 seen = vec3(0.0);
	if (part == 0) {
		seen = texture(floor_picture, at.xz / 1.2).rgb * light_at(at, vec3(0.0, 1.0, 0.0));
	} else if (part == 1) {
		seen = panel(at.xz) > 0.5 ? vec3(3.2, 3.0, 2.5) * mix(1.0, 1.0 / max(dim, 0.02), 0.12) : texture(ceiling_picture, at.xz / 1.2).rgb * light_at(at, vec3(0.0, -1.0, 0.0));
	} else if (part == 2) {
		vec3 rough = n;
		if (at.y > 1.03 && abs(n.z) > 0.5) { // The skin of the plaster, felt less from afar.
			vec2 bump = texture(plaster_bumps, vec2(at.x, -at.y) / 1.2).rg - 0.5;
			rough = normalize(n + vec3(bump.x, bump.y, 0.0) * 0.5);
		}
		seen = wall_color(at) * light_at(at, rough);
	} else if (part == 3) {
		seen = tint * COLOR.rgb * light_at(at, n);
	} else if (part == 4) {
		int bay = int(floor((at.x - X0) / BAY)) + shift;
		seen = glass_color(door_kind(bay, at.z < -6.4 ? 1 : 0), vec2(UV.x, 1.0 - UV.y));
	} else if (part == 6) { // The grain runs up, or along the rails. The door's own place is used, so that every bay's is alike.
		seen = texture(wood_picture, vec2(own.x + own.z, -own.y)).rgb * COLOR.rgb * 0.86 * light_at(at, n);
	} else if (part == 7) { // Metal mirrors the ceiling's lights, the pale walls and the dark floor.
		vec3 back = reflect(normalize(at - CAMERA_POSITION_WORLD + vec3(0.0, base_y, 0.0)), n);
		float sky = smoothstep(-0.35, 0.75, back.y);
		float lamp = pow(max(back.y, 0.0), 5.0) * 1.6;
		seen = COLOR.rgb * (mix(vec3(0.34, 0.27, 0.18), vec3(1.0, 0.94, 0.8), sky) + lamp) * (0.35 + 0.65 * light_at(at, n));
	} else {
		vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, base_y, 0.0);
		seen = far_end(eye, normalize(at - eye));
		dim = 1.0;
	}
	ALBEDO = seen * dim;
}
