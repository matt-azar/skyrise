shader_type spatial;
// The rock and the ruins of B11: finale_rock.gdshader, nearly black, with a cold light along whatever
// stands out against the storm.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_three.gdshaderinc"
#include "b11_core.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform float bright = 1.0;
uniform float meters = 3.0;
uniform float depth = 1.0;
uniform float shine = 0.0;
uniform float rim = 0.5;

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = three_sides(n);
	bvec3 shown = three_shown(w);
	vec3 p = place / meters;
	vec3 near = three(rock_color, p, w, shown);
	near = mix(vec3(dot(near, vec3(0.333))), near, 0.25); // The texture is blue.
	vec3 far = three(rock_color, p.zxy * 0.23 + 0.37, w.zxy, shown.zxy);
	float away = smoothstep(8.0, 30.0, distance(CAMERA_POSITION_WORLD, place)); // Far off only the large shapes count.
	near = mix(near, vec3(0.13), away * 0.75);
	vec3 color = near * mix(0.35, 1.9, dot(far, vec3(0.333))) * tint.rgb * bright;
	vec3 bent = normalize(n + depth * (1.0 - 0.7 * away) * three_bend(rock_normal, p, w, shown));
	vec3 light = finale_light(place, bent, COLOR.r, COLOR.gb, 0.05);
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	vec3 way = core_way(place);
	// Wet, so it glints toward the storm.
	float glint = pow(max(dot(bent, normalize(view + way)), 0.0), 30.0) * shine * COLOR.b;
	vec3 edge = core_rim(normalize(n + bent), view, way) * rim * COLOR.r * COLOR.r;
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = color * light + (edge + finale_key_b_color.rgb * glint) * (0.03 + color);
}
