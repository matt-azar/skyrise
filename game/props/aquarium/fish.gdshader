shader_type spatial;
// Everything that swims. Shoal fills INSTANCE_CUSTOM: see swim_pose().
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;

#include "water.gdshaderinc"
#include "fish_body.gdshaderinc"

varying vec3 world;
varying vec3 normal_out;
varying vec3 place;
varying vec3 still_normal;
varying flat vec2 kind;
varying flat float own;

void vertex() {
	place = VERTEX / size + vec3(0.0, 0.0, 0.5);
	still_normal = NORMAL;
	kind = UV2;
	own = INSTANCE_CUSTOM.w;
	vec3 posed = place;
	vec3 turned = NORMAL;
	swim_pose(posed, turned, INSTANCE_CUSTOM, UV2);
	VERTEX = (posed - vec3(0.0, 0.0, 0.5)) * size;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_out = normalize(mat3(MODEL_MATRIX) * turned);
}

void fragment() {
	vec3 normal = normalize(normal_out);
	vec3 view = normalize(CAMERA_POSITION_WORLD - world);
	if (!FRONT_FACING) {
		normal = -normal;
	}
	float sheen;
	float glowing;
	vec3 color = skin(place, normalize(still_normal), UV, kind, own, sheen, glowing);
	// A silver side is a mirror: it shows the water, and flashes when it catches the surface.
	vec3 back = reflect(-view, normal);
	float up = back.y;
	vec3 mirror = water_color * mix(0.5, 1.5, smoothstep(-0.8, 0.3, up)) + vec3(0.75) * smoothstep(0.25, 0.85, up);
	mirror *= light_color * light_power;
	// Wet skin catches a little light from above and at its edge.
	float edge = pow(1.0 - abs(dot(normal, view)), 4.0);
	vec3 shine = mirror * sheen + (water_color * 0.3 * edge + vec3(0.05) * pow(max(up, 0.0), 6.0)) * light_color * light_power;
	// Light comes back up from the sand, so undersides are not black.
	shine += color * light_color * light_power * 0.13 * max(-normal.y + 0.4, 0.0) * exp(-murk * max(box_max.y - world.y, 0.0));
	shine += skin_glow_color * glowing * max(glow, skin_always) * (0.45 + 1.1 * dot(color, vec3(0.3, 0.6, 0.1)));
	ALBEDO = underwater(color * (1.0 - sheen * 0.75), normal, world, CAMERA_POSITION_WORLD, shine);
}
