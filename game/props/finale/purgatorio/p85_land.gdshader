shader_type spatial;
// The marble of the mountain in the evening sun: beds and joints, lichen, grass where the paint is 0.
#include "res://game/finale/finale_light.gdshaderinc"
#include "p85_sun.gdshaderinc"
#include "res://game/finale/finale_sides.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 second_tint : source_color = vec4(1.0);
uniform float bright = 1.0;
uniform float meters = 3.0;
uniform float second_meters = 2.0;
uniform float depth = 1.0;
uniform float second_depth = 1.0;
uniform float roughness = 0.9;
uniform float second_roughness = 0.9;
uniform float shine = 0.0;
uniform sampler2D marble : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float paving = 0.0; // Slabs trodden flat, which are in rock_color, rather than cliff.
uniform float distant = 0.0; // The far mountain: wide shapes only, and no picture of the sun.

uniform vec3 low : source_color = vec3(0.9, 0.7, 0.5); // The air at the horizon, as in purgatorio_sky.gdshaderinc,
uniform vec3 band : source_color = vec3(1.0, 0.6, 0.3); // and what the sun adds to it on its side.
uniform float band_bright = 0.5;
uniform vec3 hollow = vec3(0.0); // A round hole: x, z and radius. The open earth lies in it.

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w = sides_that_count(w);
	vec3 p = (place - sun_origin);
	if (hollow.z > 0.0 && distance(p.xz, hollow.xy) < hollow.z) {
		discard;
	}
	vec3 q = p / meters;
	float far = distance(place, CAMERA_POSITION_WORLD);
	bool low_ = finale_detail < 0.25;
	bvec3 shown = greaterThan(w + fwidth(w), vec3(0.0)); // The same for the four pixels shaded together, or a texture's size is lost.
	vec3 near = three(marble, q * 0.8, w);
	float wide = dot(three(marble, q.zxy * 0.17 + 0.37, w.zxy), vec3(0.333));
	vec3 color = near * mix(vec3(0.76, 0.77, 0.80), vec3(1.16, 1.15, 1.11), smoothstep(0.40, 0.75, wide)) * tint.rgb * bright;
	if (paving > 0.0 && shown.y) {
		float slab = dot(texture(rock_color, q.xz).rgb, vec3(0.333));
		color *= mix(1.0, smoothstep(0.04, 0.42, slab) * 0.75 + 0.45, w.y);
	}
	// Beds that dip gently, warmer and grayer in turn, with rain stains hanging from the joints.
	float bed = p.y * 0.95 + p.z * 0.055 + wide * 1.1;
	float steep = 1.0 - smoothstep(0.35, 0.75, n.y);
	if (steep + fwidth(steep) > 0.0) {
		float stripe = texture(second_color, vec2(bed * 0.23, 0.31)).g;
		color *= mix(vec3(1.0), mix(vec3(0.80, 0.77, 0.74), vec3(1.10, 1.05, 0.98), smoothstep(0.2, 0.6, stripe)), steep * 0.8);
		float run = texture(marble, vec2(p.z * 0.16 + p.x * 0.09, p.y * 0.012)).g;
		color *= mix(1.0, 0.80, smoothstep(0.68, 0.45, run) * steep);
	}
	vec2 bump_x = vec2(0.0);
	vec2 bump_y = vec2(0.0);
	vec2 bump_z = vec2(0.0);
	float relief = low_ ? smoothstep(16.0, 9.0, far * 3.0 / meters) : 1.0; // On Low the cracks far off are left to the color.
	if (relief + fwidth(relief) > 0.0) {
		if (shown.x) {
			bump_x = (texture(rock_normal, q.zy).xy * 2.0 - 1.0) * relief;
		}
		if (shown.y) {
			bump_y = (texture(rock_normal, q.xz).xy * 2.0 - 1.0) * relief;
		}
		if (shown.z) {
			bump_z = (texture(rock_normal, q.xy).xy * 2.0 - 1.0) * relief;
		}
	}
	vec3 cut = vec3(length(bump_x), length(bump_y), length(bump_z));
	color *= 1.0 - 0.42 * smoothstep(0.25, 0.85, dot(cut, w)); // Dirt in the cracks.
	float second = 1.0 - smoothstep(0.30, 0.62, COLOR.a + (dot(near, vec3(0.333)) - 0.6) * 0.7);
	vec3 bent = normalize(n + depth * (1.0 - second * 0.7) * (vec3(0.0, bump_x.y, bump_x.x) * w.x + vec3(bump_y.x, 0.0, bump_y.y) * w.y + vec3(bump_z.x, bump_z.y, 0.0) * w.z));
	if (wide + fwidth(wide) > 0.55) {
		float lichen = smoothstep(0.50, 0.30, texture(second_color, p.xz * 0.13 + p.y * 0.09).g) * smoothstep(0.55, 0.8, wide);
		color = mix(color, vec3(0.56, 0.47, 0.25), lichen * 0.30);
	}
	if (second + fwidth(second) > 0.0) {
		vec3 turf = three(second_color, p / second_meters, w);
		vec3 turf_wide = low_ ? texture(second_color, p.zx / second_meters * 0.17).rgb : three(second_color, p.zxy / second_meters * 0.17, w.zxy);
		turf = turf * (0.55 + turf_wide * 1.6) * second_tint.rgb;
		color = mix(color, turf, second);
	}
	float open = COLOR.r;
	float seen = COLOR.g;
	if (distant < 0.5) {
		seen = low_ && second > 0.97 ? 0.0 : sunlight_on(place, n, dot(n, sun_way));
		if (second > 0.0) { // Grass is lit even where the ground is nearly level.
			seen = mix(seen, sunlight(place + n * 0.05, 0.08, low_ && far > 20.0 ? 0 : 1), second);
		}
	}
	float onto = clamp((dot(bent, sun_way) + 0.06) / 1.06, 0.0, 1.0);
	// Grass stands up and catches the low sun that the ground would not.
	onto = mix(onto, 0.34 + 0.4 * onto, second * (1.0 - distant * 0.5));
	vec3 light = mix(finale_ground.rgb, finale_sky.rgb, bent.y * 0.5 + 0.5) * open * open;
	light += finale_key_a_color.rgb * seen * onto + finale_key_b_color.rgb * max(dot(bent, finale_key_b.xyz), 0.0) * open;
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	float glint = pow(max(dot(bent, normalize(view + sun_way)), 0.0), 30.0) * shine * seen * (1.0 - second);
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = mix(roughness, second_roughness, second);
	SPECULAR = 0.25;
	AO = open;
	AO_LIGHT_AFFECT = 0.5;
	vec3 lit = color * light + finale_key_a_color.rgb * glint;
	// Air lies before whatever is far off, gold where the sun stands in it.
	float toward = dot(normalize(-view.xz + vec2(0.0001)), normalize(sun_way.xz + vec2(1e-12))) * 0.5 + 0.5;
	vec3 air = low + band * band_bright * (0.12 + 0.88 * toward * toward * toward);
	lit = mix(lit, air * 0.86, 0.72 * (1.0 - exp(-max(far - 22.0, 0.0) / 170.0)));
	EMISSION = lit;
}
