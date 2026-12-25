shader_type spatial;
// Ice that broke and froze again: blue where it is clean, white along its edges, and snow on whatever is level.
// Its light is painted in the points' colors, as in finale_rock.gdshader.
#include "res://game/finale/finale_light.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // Snow.
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cracks : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D frost : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

vec3 three(sampler2D from, vec3 p, vec3 w) {
	return texture(from, p.zy).rgb * w.x + texture(from, p.xz).rgb * w.y + texture(from, p.xy).rgb * w.z;
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	vec3 slide = refract(-view, n, 1.0 / 1.31);
	vec3 c = three(cracks, place / 6.0, w);
	vec3 inner = three(cracks, (place + slide * 0.35) / 4.1 + 0.3, w);
	vec3 deeper = three(cracks, (place + slide * 0.9) / 7.7 + 0.6, w);
	float air = three(frost, (place + slide * 0.2) / 5.0, w).g;
	vec3 rime = three(frost, place / 3.3, w);
	vec3 bump = three(rock_normal, place / 1.7, w) * 2.0 - 1.0;
	float snow = 1.0 - smoothstep(0.35, 0.65, COLOR.a + (rime.b - 0.5) * 0.6);
	vec3 bent = normalize(n + vec3(bump.x, 0.0, bump.y) * (0.25 + 0.5 * snow));
	vec3 light = finale_light(place, bent, COLOR.r, COLOR.gb, 0.25);
	vec3 blue = vec3(0.10, 0.30, 0.46) * (0.5 + 1.2 * inner.b + 0.8 * deeper.b) + vec3(0.5, 0.7, 0.82) * (c.r * 0.6 + inner.r * 0.35 + deeper.r * 0.2 + air * 0.35 + rime.r * 0.22);
	vec3 color = mix(blue, three(rock_color, place / 1.7, w) * vec3(0.80, 0.90, 1.0), snow);
	vec3 way = normalize(finale_key_a.xyz - place);
	float reach = pow(clamp(1.0 - pow(abs(distance(finale_key_a.xyz, place) / max(finale_key_a.w, 0.01)), 2.0), 0.0, 1.0), 2.0) * COLOR.g;
	float glint = pow(max(dot(bent, normalize(view + way)), 0.0), 70.0) * (1.0 - snow * 0.8);
	float through = pow(max(dot(-view, way), 0.0), 3.0) * 0.12 * (1.0 - snow); // Thin edges glow against the light.
	float edge = pow(abs(1.0 - max(dot(bent, view), 0.0)), 4.0);
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = mix(0.25, 0.9, snow);
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = color * light + finale_key_a_color.rgb * reach * (glint * 0.7 + (through + edge * 0.10) * vec3(0.35, 0.65, 0.9)) + finale_sky.rgb * edge * 0.6 * COLOR.r;
}
