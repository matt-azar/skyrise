shader_type spatial;
// The land of B16: finale_rock.gdshader, with fire falling on the sand and red water beside the banks.
#include "b16_fire.gdshaderinc"
#include "res://game/finale/finale_sides.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // Sand, where the paint is 0.
uniform sampler2D second_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 second_tint : source_color = vec4(1.0);
uniform float bright = 1.0;
uniform float meters = 3.0;
uniform float second_meters = 2.0;
uniform float depth = 1.0;
uniform float second_depth = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.9;
uniform float second_roughness : hint_range(0.0, 1.0) = 0.9;
uniform float shine = 0.0;
uniform float beds = 0.0; // How much a cliff shows its beds from far off.

uniform float foot = 0.0; // How much lighter the cliff is round the landing.

uniform bool loose = false; // The last stone moves, and its grain with it.
uniform vec3 hung = vec3(0.0); // Where it was carved.

varying vec3 place;
varying vec3 mine;
varying vec3 facing;

const vec3 BLOOD = vec3(1.0, 0.085, 0.02);

// Ripples the wind left, before it stopped.
float ripple(vec2 p) {
	float bent = f_cloud(p * 0.35) * 5.0 + f_cloud(p * 1.1) * 1.3;
	float wave = sin(p.y * 14.0 + p.x * 4.0 + bent * 3.0);
	return wave * 0.5 * smoothstep(0.25, 0.6, f_cloud(p * 0.22 + 7.0));
}

float r_of(vec3 p) {
	return distance(p.xz, vec2(0.0, MIDDLE));
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mine = loose ? VERTEX + hung : place;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w = sides_that_count(w);
	vec3 p = mine / meters;
	float far = distance(CAMERA_POSITION_WORLD, place);
	vec3 near = three(rock_color, p, w);
	vec3 wider = three(rock_color, p.zxy * 0.23 + 0.37, w.zxy);
	vec3 color = near * mix(vec3(0.7), vec3(1.4), dot(wider, vec3(0.333))) * tint.rgb * bright;
	float sand = 1.0 - smoothstep(0.35, 0.65, COLOR.a + (dot(near, vec3(0.333)) - 0.3) * 0.4);
	vec3 bent = n + depth * (1.0 - sand) * three_bump(rock_normal, p, w);
	if (sand > 0.01) {
		vec3 grains = three(second_color, place / second_meters, w) * mix(0.8, 1.15, f_cloud(place.xz * 0.6));
		color = mix(color, grains * second_tint.rgb, sand);
		vec3 bump = three_bump(second_normal, place / second_meters, w) * second_depth;
		float fades = smoothstep(26.0, 6.0, far);
		if (fades > 0.0) {
			float e = 0.03;
			float h = ripple(place.xz);
			bump += vec3(h - ripple(place.xz + vec2(e, 0.0)), 0.0, h - ripple(place.xz + vec2(0.0, e))) * 0.62 * fades;
		}
		bent += bump * sand;
	}
	// The dike is laid of long blocks.
	float across = place.x - dike_bend(place.z);
	if (!loose && place.z < -3.0 && r_of(place) > ABYSS - 5.0 && place.y - base > -0.75 && place.y - base < 0.1 && n.y > 0.5 && across > -1.2 && across < 7.6) {
		vec2 block = vec2(across / 0.95 + 0.4, place.z / 1.7);
		block.y += 0.5 * mod(floor(block.x), 2.0) + 0.13 * floor(block.x);
		vec2 gap = min(fract(block), 1.0 - fract(block)) * vec2(0.95, 1.7) + 0.035 * (f_cloud(place.xz * 5.0) - 0.5);
		float joint = smoothstep(0.045, 0.015, min(gap.x, gap.y)) * (1.0 - sand);
		color *= (1.0 - 0.8 * joint) * mix(1.0, mix(0.72, 1.18, f_hash(floor(block) + 0.5)), 1.0 - sand);
		bent.xz += (f_hash(floor(block) + 7.5) - 0.5) * 0.22 * (1.0 - sand);
	}
	if (beds > 0.0) {
		float round_ = atan(place.x, place.z - MIDDLE) * 48.0;
		float lift = place.y - base;
		// Beds of uneven thickness, thrown a little here and there where the rock has cracked.
		// Near a crack they bend, so that no layer ends at a straight line.
		float crack = round_ * 0.09 + f_cloud(vec2(round_ * 0.05, lift * 0.03)) * 2.0;
		float turn = smoothstep(0.7, 1.0, fract(crack));
		float slip = floor(crack);
		float thrown = mix(f_hash(vec2(slip, 4.0)), f_hash(vec2(floor(slip + 1.0 + 0.5), 4.0)), turn);
		float at_ = lift + f_cloud(vec2(round_ * 0.03, lift * 0.02)) * 7.0 + thrown * 2.4;
		float thick = f_cloud(vec2(at_ * 0.33, 3.0)) * 0.55 + f_cloud(vec2(at_ * 1.15, 11.0 + round_ * 0.012)) * 0.45;
		float seam = smoothstep(0.35, 0.65, f_cloud(vec2(round_ * 0.06, at_ * 0.21))) * smoothstep(0.10, 0.0, abs(fract(at_ * 0.21 + 0.3 * f_cloud(vec2(at_ * 0.1, 5.0))) - 0.5));
		float broken = f_cloud(vec2(round_ * 0.8 + (slip + turn) * 3.0, lift * 0.45)) * 0.6 + f_cloud(vec2(round_ * 2.6, lift * 1.6)) * 0.4;
		float steep = smoothstep(0.75, 0.35, abs(n.y)) * beds;
		color *= mix(1.0, (0.42 + 1.05 * smoothstep(0.25, 0.75, thick)) * (0.50 + 1.0 * broken) * (1.0 - 0.65 * seam), steep);
		bent.y += ((thick - 0.5) * 1.0 - seam * 0.8) * steep;
		bent.xz += (broken - 0.5) * 0.9 * steep;
	}
	bent = normalize(bent);
	color *= 1.0 + foot * smoothstep(1.0, 0.55, length((place - vec3(-6.0, base - 128.0, -70.0)) / vec3(12.0, 29.0, 14.0)));
	vec3 light = finale_light(place, bent, COLOR.r, loose ? vec2(0.9, 0.0) : COLOR.gb, 0.1);
	vec4 fire = fire_light(place, bent, TIME);
	light += fire.rgb * mix(0.35, 1.0, COLOR.r);
	// The river and the brook glow on what is next to them, and what is under them is dark.
	float r = distance(place.xz, vec2(0.0, MIDDLE));
	float y = place.y - base;
	float u = abs(place.x - dike_bend(place.z) - 4.1);
	float to_water = min(max(abs(r - 127.0) - 7.5, 0.0), place.z < 14.0 && place.z > MIDDLE && r > ABYSS ? max(u - 1.2, 0.0) * 1.8 : 50.0);
	float wet = smoothstep(-0.42, -0.62, y) * smoothstep(-16.0, -5.0, y) * smoothstep(1.2, 0.2, to_water);
	color = mix(color, color * vec3(0.30, 0.10, 0.08), wet);
	light += BLOOD * 0.28 * exp(-to_water * 0.75) * smoothstep(2.5, -0.5, y) * (0.12 + 0.88 * smoothstep(-26.0, -3.0, y)) * COLOR.r * (0.6 + 0.4 * f_cloud(place.xz * 0.7 + TIME * 0.4));
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	vec3 way = normalize(finale_key_a.xyz - place);
	float glint = min(pow(max(dot(bent, normalize(view + way)), 0.0), 40.0), 0.3) * (shine * (1.0 - sand) + wet * 0.5) * COLOR.g * exp(-far * 0.05);
	ALBEDO = color * (1.0 - 0.75 * min(fire.w, 1.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = mix(mix(roughness, second_roughness, sand), 0.35, wet);
	SPECULAR = 0.3;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = color * light + finale_key_a_color.rgb * glint + mix(FIRE, vec3(1.0, 0.62, 0.22), min(fire.w, 1.0)) * fire.w * 5.0 * (0.6 + 0.8 * f_cloud(place.xz * 14.0 - TIME * 0.8));
}
