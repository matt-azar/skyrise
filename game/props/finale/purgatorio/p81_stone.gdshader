shader_type spatial;
// The stone of 81. As purgatorio_marble.gdshader, in the colors of p81_livid.gdshaderinc. `home` is where a piece
// lay before it moved, so that its grain goes along with it. Fine veins in it take the light when the sun comes.
#include "res://game/finale/finale_light.gdshaderinc"
#include "p81_livid.gdshaderinc"
#include "res://game/finale/finale_sides.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // Where the paint is 0.
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 second_tint : source_color = vec4(1.0);
uniform float bright = 1.0;
uniform float meters = 3.0;
uniform float second_meters = 2.0;
uniform float depth = 1.0;
uniform float second_depth = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.9;
uniform float second_roughness : hint_range(0.0, 1.0) = 0.9;
uniform float bed = 1.9;
uniform float joints = 1.0;
uniform float shine = 0.0;
instance uniform vec3 home = vec3(0.0);

varying vec3 at;
varying vec3 place;
varying vec3 facing;
varying vec3 grown;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	place = VERTEX + home;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	grown = NORMAL;
}

// Whether a layer of this strength shows here or in a neighboring point, which has to read the same textures.
bool counts(float strength) {
	return strength + fwidth(strength) > 0.002;
}

void fragment() {
	bool low = finale_detail < 0.25; // On Low, layers that don't show are not read. High and Medium read them all.
	vec3 n = normalize(grown);
	// Under a ledge the smoothed normal points out though the stone lies flat, and a texture laid by it would smear.
	vec3 plain = normalize(cross(dFdx(place), dFdy(place)) + vec3(1e-12));
	plain *= sign(dot(plain, n));
	n = normalize(mix(n, plain, smoothstep(0.99, 0.93, dot(plain, n))));
	vec3 w = pow(abs(n), vec3(5.0));
	w = sides_that_count(w);
	vec3 p = place / meters;
	vec3 near = three(rock_color, p, w);
	float dist = distance(CAMERA_POSITION_WORLD, at);
	float close = exp(-dist * 0.09);
	float small = 0.45;
	if (!low || close > 0.38) {
		small = mix(0.45, level(three(rock_color, place.yzx / 0.62, w.yzx)), low ? smoothstep(0.38, 0.55, close) : 1.0);
	}
	vec3 far;
	if (low) {
		vec3 q = p.zxy * 0.19 + 0.37;
		far = texture(rock_color, vec2(q.x + q.y * 0.55, q.z - q.y * 0.55)).rgb; // Askew, so that it stretches little on any side.
	} else {
		far = three(rock_color, p.zxy * 0.19 + 0.37, w.zxy);
	}
	float gray = clamp(level(near) + (small - 0.45) * 0.55 * close, 0.0, 1.0);
	gray = mix(gray, 0.5, 0.65 * smoothstep(60.0, 180.0, dist)); // A texture that repeats would show as a weave.
	float wide = level(far);
	float wall = 1.0 - smoothstep(0.45, 0.8, abs(n.y));
	// Beds that sweep up and down, as if the stone had been kneaded.
	float layer = (place.y + place.x * 0.06 + 0.75 * sin(place.z * 0.16 + place.y * 0.05) + 0.25 * sin(place.z * 0.47 + 1.0) + (wide - 0.5) * 0.12 + (gray - 0.5) * 0.03) / bed;
	float which = floor(layer);
	float into = layer - which;
	float kind = fract(sin(which * 12.9898) * 43758.55);
	float fine = fract(layer * 5.0 + kind);
	float joint = smoothstep(0.05, 0.0, min(into, 1.0 - into)) * joints * wall;
	float thread = smoothstep(0.10, 0.0, abs(fine - 0.5)) * wall * joints;
	float calm = smoothstep(45.0, 140.0, dist);
	vec3 color = livid(place, gray, wide, kind, smoothstep(-0.3, 0.6, dot(normalize(facing), normalize(finale_key_a.xyz)))) * tint.rgb * bright;
	color *= 1.0 - 0.62 * joint - 0.16 * thread * exp(-dist * 0.03);
	color *= mix(0.86, 1.12, mix(fract(kind * 7.0 + floor(layer * 5.0) * 0.37), 0.5, calm) * wall + (1.0 - wall) * 0.5);
	vec2 run = w.x > w.z ? place.zy : place.xy;
	// Broad and blurred: fine ones look like fur along the ledges.
	float runs = 1.0 - smoothstep(0.05, 0.35, max(abs(normalize(grown).y), 0.7 * abs(plain.y)));
	if (!low || counts(runs)) {
		float streak = level(texture(rock_color, run * vec2(0.083, 0.011) + 0.4, 3.0).rgb);
		color *= mix(vec3(1.0), vec3(0.50, 0.50, 0.58), smoothstep(0.55, 0.28, streak) * runs * mix(0.7, 0.25, close) * mix(1.0, 0.3, smoothstep(50.0, 150.0, dist)));
	}
	// Flat stone has stains and hairline cracks.
	float flat_ = smoothstep(0.7, 0.95, n.y);
	if (!low || counts(flat_)) {
		float stain = dot(texture(rock_color, place.xz * 0.055 + 0.21, 2.0).rgb, vec3(0.333)) * 12.5 - 0.375;
		float hair = dot(texture(rock_color, place.zx * 0.10 + 0.6, 3.0).rgb, vec3(0.333)) * 12.5 - 0.375;
		float crack = smoothstep(0.035, 0.0, abs(hair - 0.5)) * smoothstep(0.35, 0.55, wide);
		color *= mix(1.0, mix(0.70, 1.10, smoothstep(0.25, 0.65, stain)) * (1.0 - 0.45 * crack * exp(-dist * 0.06)), flat_);
	}
	// Pale lichen in rounds.
	float rounds = smoothstep(0.62, 0.7, wide);
	if (!low || counts(rounds)) {
		float round_ = level(texture(rock_color, (w.y > 0.5 ? place.xz : run) * 0.9).rgb);
		color = mix(color, mix(vec3(0.62, 0.64, 0.58), vec3(0.85, 0.72, 0.45), sunlit) * bright * 0.8, rounds * smoothstep(0.6, 0.8, round_) * 0.35);
	}
	float creep = 0.5 * (joint * 0.4 + (0.5 - wide) * 0.4);
	float second = 1.0 - smoothstep(0.30, 0.70, COLOR.a + (gray - 0.5) * 0.5 - creep);
	second *= smoothstep(0.3, 0.7, n.y);
	vec3 bent = vec3(0.0);
	if (!low || dist < 26.0) { // Farther off it only shimmers.
		bent = depth * mix(1.0, second_depth, second) * three_bump(rock_normal, p, w) * (low ? smoothstep(26.0, 14.0, dist) : 1.0);
	}
	bent = normalize(normalize(facing) + bent - vec3(0.0, joint * 0.4, 0.0));
	if (!low || counts(second)) {
		vec3 over = three(second_color, place / second_meters, w);
		color = mix(color, mix(over, vec3(dot(over, vec3(0.4, 0.5, 0.1))), 0.45 * (1.0 - sunlit * 0.6)) * second_tint.rgb * mix(1.0, 1.35, sunlit), second);
	}
	if (!low || close > 0.5) {
		vec2 chip = texture(rock_normal, (w.y > 0.5 ? place.xz : run) / 0.62).xy * 2.0 - 1.0;
		bent = normalize(bent + (low ? smoothstep(0.5, 0.65, close) : 1.0) * close * 0.7 * smoothstep(0.55, 0.9, max(w.x, max(w.y, w.z))) * (1.0 - second) * (w.y > 0.5 ? vec3(chip.x, 0.0, chip.y) : (w.x > w.z ? vec3(0.0, chip.y, chip.x) : vec3(chip.x, chip.y, 0.0))));
	}
	vec3 light = finale_light(at, bent, COLOR.r, COLOR.gb, 0.12);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 way = normalize(finale_key_a.w < 0.0 ? finale_key_a.xyz : finale_key_a.xyz - at);
	float glint = pow(max(dot(bent, normalize(view + way)), 0.0), 30.0) * shine * COLOR.g * exp(-distance(CAMERA_POSITION_WORLD, at) * 0.05);
	// It has rained in the night, and flat stone gives back the pale sky.
	float grazing = pow(1.0 - clamp(dot(normalize(facing + bent * 0.5), view), 0.0, 1.0), 4.0) * smoothstep(0.6, 0.95, n.y) * COLOR.r;
	float to_sun = pow(max(dot(normalize(-view.xz + vec2(1e-12)), normalize(finale_key_a.xz + vec2(1e-12))), 0.0), 4.0);
	vec3 sheen = mix(finale_sky.rgb, finale_key_a_color.rgb, 0.15 + 0.35 * to_sun) * grazing * (0.35 + 0.9 * to_sun) * smoothstep(0.75, 0.25, gray) * mix(1.0, 0.35, sunlit) * (1.0 - second);
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = mix(roughness, second_roughness, second);
	SPECULAR = 0.3;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = color * light + finale_key_a_color.rgb * glint * (1.0 - second) + sheen;
}
