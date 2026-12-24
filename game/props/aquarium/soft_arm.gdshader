shader_type spatial;
// The octopus's arms, under water.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "water.gdshaderinc"
#include "soft_skin.gdshaderinc"
#include "soft_arm.gdshaderinc"

varying vec3 world;
varying vec3 normal_out;
varying vec3 place;
varying float inner;

void vertex() {
	vec3 at;
	vec3 out_way;
	place = vec3(UV.x * 1.7 + VERTEX.x, VERTEX.y, UV.y * 0.95);
	inner = UV2.y > 1.5 ? 0.0 : (UV2.y > 0.5 ? 1.0 : smoothstep(0.1, 0.8, -NORMAL.y));
	place_arm(VERTEX, NORMAL, UV, UV2, at, out_way);
	at += out_way * (cloud(place * 40.0) - 0.4) * 0.016 * bumps * (1.0 - UV.y) * (1.0 - inner);
	world = (MODEL_MATRIX * vec4(at, 1.0)).xyz;
	normal_out = normalize(mat3(MODEL_MATRIX) * out_way);
	VERTEX = at;
	NORMAL = out_way;
}

void fragment() {
	vec3 to_camera = normalize(CAMERA_POSITION_WORLD - world);
	vec3 normal = normalize(normal_out);
	bool web = UV2.y > 1.5;
	float under = inner;
	if (web && dot(normal, to_camera) < 0.0) {
		normal = -normal;
		under = 0.55;
	}
	vec3 color = skin(place, world, under);
	if (UV2.y > 0.5 && !web) { // Suckers: a pale rim, a dark cup.
		color = mix(color * 1.12, color * 0.38, smoothstep(0.55, 0.0, UV2.x));
	}
	// Wet things catch the light at their edges.
	float rim = pow(1.0 - max(dot(normal, to_camera), 0.0), 3.0);
	vec3 half_way = normalize(to_camera + vec3(0.2, 1.0, 0.1));
	float gloss = pow(max(dot(normal, half_way), 0.0), 40.0);
	vec3 lit = light_color * light_power;
	// The room beyond the glass lights the side that faces it.
	color = color * (1.0 + 0.55 * max(dot(normal, to_camera), 0.0));
	ALBEDO = underwater(color, normal, world, CAMERA_POSITION_WORLD, lit * (rim * color * 0.45 + gloss * 0.1 * (1.0 - camo * 0.8)));
}
