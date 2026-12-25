shader_type spatial;
// The marble of the seventh terrace: finale_rock.gdshader, with colors in its beds and with
// firelight that is never still.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_sides.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // Smoother, where people walk.
uniform sampler2D second_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 second_tint : source_color = vec4(1.0);
uniform float bright = 1.0;
uniform float meters = 3.0;
uniform float second_meters = 2.0;
uniform float depth = 1.0;
uniform float shine = 0.0;
uniform float flicker = 1.0; // How restless the first light is.

uniform vec4 jets[6]; // The cracks that burn: where each lights the rock from, and its size.

varying vec3 place;
varying vec3 facing;
varying float burns;

float lump(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 k = vec4(dot(i, vec3(12.9, 78.2, 37.7)), dot(floor(i + vec3(1, 0, 0) + 0.5), vec3(12.9, 78.2, 37.7)), dot(floor(i + vec3(0, 1, 0) + 0.5), vec3(12.9, 78.2, 37.7)), dot(floor(i + vec3(1, 1, 0) + 0.5), vec3(12.9, 78.2, 37.7)));
	vec4 c = mix(fract(sin(k) * 43758.5), fract(sin(k + 37.7) * 43758.5), f.z);
	return mix(mix(c.x, c.y, f.x), mix(c.z, c.w, f.x), f.y);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	burns = 0.0;
	for (int i = 0; i < 6; i++) {
		vec3 to = jets[i].xyz - place;
		float far = dot(to, to) / max(jets[i].w * jets[i].w, 0.01);
		float beats = 0.75 + 0.18 * sin(TIME * 9.0 + float(i) * 2.3) + 0.12 * sin(TIME * 15.7 + float(i) * 4.1);
		burns += beats * jets[i].w * clamp(dot(facing, normalize(to + vec3(0.0, 1e-4, 0.0))) * 0.7 + 0.4, 0.0, 1.0) * max(1.0 / (1.0 + 2.5 * far) - 0.03, 0.0);
	}
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w = sides_that_count(w);
	vec3 p = place / meters;
	vec3 near = three(rock_color, p, w);
	float wide = dot(texture(rock_color, p.zy * 0.21 + 0.37).rgb * w.x + texture(rock_color, p.xz * 0.21).rgb * w.y + texture(rock_color, p.xy * 0.21 + 0.6).rgb * w.z, vec3(0.333));
	// Marble is mostly gray and white, and the texture is of a browner kind.
	near = mix(near, vec3(dot(near, vec3(0.3, 0.55, 0.15))), 0.55);
	vec3 color = near * mix(0.7, 1.4, wide) * tint.rgb * bright;
	float bed = place.y + 0.10 * place.x - 0.05 * place.z;
	float band = lump(vec3(place.x * 0.10, bed * 1.1, place.z * 0.10));
	color *= mix(vec3(0.80, 0.80, 0.84), vec3(1.14, 1.07, 0.98), smoothstep(0.25, 0.75, band));
	color = mix(color, color * vec3(1.0, 0.74, 0.56), smoothstep(0.70, 0.9, lump(vec3(place.x * 0.2, bed * 2.3 + 9.0, place.z * 0.2))) * 0.55); // Rust in the beds.
	vec3 bent = n + depth * three_bump(rock_normal, p, w);
	float worn = 1.0 - smoothstep(0.3, 0.7, COLOR.a + (wide - 0.4) * 0.8);
	vec3 smoother = three(second_color, place / second_meters, w);
	smoother = mix(smoother, vec3(dot(smoother, vec3(0.333))), 0.4) * second_tint.rgb;
	color = mix(color, smoother, worn * 0.85);
	bent = mix(bent, n + 0.7 * three_bump(second_normal, place / second_meters, w), worn);
	bent = normalize(bent);
	vec2 reaches = COLOR.gb;
	// The light of the fire comes from many tongues, so it wanders.
	vec3 off = normalize(place - finale_key_a.xyz) * 2.2;
	float dance = lump(vec3(off.x * 2.0, off.y * 2.0 - TIME * 2.6, off.z * 2.0 + TIME * 1.3)) * 0.6 + lump(vec3(off.zx * 4.5, TIME * 3.7 - off.y * 3.0)) * 0.4;
	reaches.x *= mix(1.0, 0.35 + 1.35 * dance, flicker);
	vec3 light = finale_light(place, bent, COLOR.r, reaches, 0.1);
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	vec3 way = normalize(finale_key_a.w < 0.0 ? finale_key_a.xyz : finale_key_a.xyz - place);
	float glint = pow(max(dot(bent, normalize(view + way)), 0.0), 34.0) * shine * reaches.x * COLOR.r * exp(-distance(CAMERA_POSITION_WORLD, place) * 0.05);
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = color * light + finale_key_a_color.rgb * glint + color * vec3(1.0, 0.30, 0.055) * burns * 1.7;
}
