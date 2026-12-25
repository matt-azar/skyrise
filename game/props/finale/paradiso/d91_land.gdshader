shader_type spatial;
// Red porphyry and garnet, rough where it is broken and polished where it is laid. Gold is where the
// points' alpha is 1, and in the circles let into the floor, which are drawn here so that they are exact.
#include "d91_cross.gdshaderinc"

uniform sampler2D rock_color : source_color, hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(0.36, 0.045, 0.06, 1.0); // Garnet.
uniform vec4 second_tint : source_color = vec4(0.16, 0.012, 0.035, 1.0); // Wine, in its clouds.
uniform vec3 gold : source_color = vec3(0.95, 0.6, 0.2);
uniform float meters = 5.0;
uniform float depth = 1.0;
uniform float bright = 1.0;
uniform float shine = 0.0; // 1 is polished.
uniform float laid = 0.0; // 1 has the joints and circles of the bowl.
uniform vec2 seen = vec2(0.0);

varying vec3 place;
varying vec3 facing;

vec3 three(sampler2D from, vec3 p, vec3 w) {
	return texture(from, p.zy).rgb * w.x + texture(from, p.xz).rgb * w.y + texture(from, p.xy).rgb * w.z;
}

vec3 grain(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float cloud(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(grain(i).x, grain(i + vec3(1, 0, 0)).x, f.x), mix(grain(i + vec3(0, 1, 0)).x, grain(i + vec3(1, 1, 0)).x, f.x), f.y);
	float high = mix(mix(grain(i + vec3(0, 0, 1)).x, grain(i + vec3(1, 0, 1)).x, f.x), mix(grain(i + vec3(0, 1, 1)).x, grain(i + vec3(1, 1, 1)).x, f.x), f.y);
	return mix(low, high, f.z);
}

// A line of a width in meters that stays smooth far away, where it fades and does not break up.
float line(float off, float half_wide) {
	float soft = max(fwidth(off), 0.004);
	return smoothstep(half_wide + soft, half_wide - soft * 0.5, abs(off)) * clamp(half_wide * 2.6 / soft, 0.0, 1.0);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 p = place / meters;
	float high = place.y - cross_at.y + 19.4; // Above the bowl.
	float far = distance(CAMERA_POSITION_WORLD, place);
	vec3 near = three(rock_color, p, w);
	vec3 wide = three(rock_color, p.zxy * 0.23 + 0.37, w.zxy);
	vec2 bump_x = texture(rock_normal, p.zy).xy * 2.0 - 1.0;
	vec2 bump_y = texture(rock_normal, p.xz).xy * 2.0 - 1.0;
	vec2 bump_z = texture(rock_normal, p.xy).xy * 2.0 - 1.0;
	vec3 bump = vec3(0.0, bump_x.y, bump_x.x) * w.x + vec3(bump_y.x, 0.0, bump_y.y) * w.y + vec3(bump_z.x, bump_z.y, 0.0) * w.z;

	// Porphyry: a dark ground in clouds, with pale crystals in it, fine and coarse.
	float soft = cloud(place * 0.31) * 0.55 + cloud(place * 1.3 + 7.0) * 0.3 + cloud(place * 5.1) * 0.15;
	float gray = dot(near, vec3(0.333));
	vec3 stone = mix(second_tint.rgb, tint.rgb, smoothstep(0.3, 0.68, soft)) * mix(vec3(0.6), vec3(1.5), dot(wide, vec3(0.333))) * mix(1.0, 0.25 + 1.6 * smoothstep(0.15, 0.75, gray), 1.0 - shine * 0.75) * bright;
	stone = mix(stone, stone * vec3(1.35, 0.75, 1.3), smoothstep(0.55, 0.8, cloud(place * 0.13 + 3.0))); // Some of it is nearer to plum.
	vec3 q = place * 44.0 + (cloud(place * 9.0) - 0.5) * 1.5;
	vec3 own = grain(floor(q));
	vec3 inside = abs(fract(q) - 0.5 - (own - 0.5) * 0.4);
	float crystal = step(0.78, own.x) * smoothstep(0.34, 0.2, max(inside.x, max(inside.y, inside.z))) * clamp(1.15 - length(fwidth(q)) * 3.5, 0.0, 1.0);
	stone = mix(stone, mix(vec3(0.5, 0.2, 0.2), vec3(0.75, 0.5, 0.45), own.y), crystal * 0.17);
	stone += tint.rgb * 0.07 * clamp(far * 0.13 - 0.25, 0.0, 1.0); // From afar the crystals only lighten it.

	float leaf = smoothstep(0.35, 0.65, COLOR.a);
	float joint = 0.0;
	float plate = 0.5;
	if (laid > 0.5) {
		vec2 flat_ = place.xz - cross_at.xz;
		float r = length(flat_);
		float a = atan(flat_.x, flat_.y);
		if (r > 37.0) {
			float beside = min(abs(flat_.x), abs(flat_.y));
			leaf = max(leaf, max(line(beside - 0.95, 0.03), line(beside - 1.06, 0.012)));
		}
		if (n.y > 0.7) {
			// Slabs laid in rings, fewer toward the middle.
			float rings = r < 37.0 ? 2.0 : 1.36;
			float ring = floor(r / rings);
			float parts = r < 6.0 ? 16.0 : floor(ring * rings * 6.283 / 2.6 / 4.0) * 4.0 + 4.0;
			float turn = a / 6.2832 * parts + (mod(ring, 2.0) < 0.5 ? 0.0 : 0.5);
			plate = grain(vec3(ring, floor(turn), 3.0)).x;
			joint = max(line((fract(turn + 0.5) - 0.5) * 6.2832 * r / parts, 0.011), high < 0.05 || r < 5.0 ? line((fract(r / rings + 0.5) - 0.5) * rings, 0.011) : 0.0);
			float inlay = 0.0;
			if (high < 0.05) {
				// The sign of the place: a circle of three lines, with pearls between them, and its quadrants.
				inlay = max(line(r - 34.0, 0.14), max(line(r - 35.6, 0.05), line(r - 32.4, 0.05)));
				float pearl = a / 6.2832 * 144.0;
				inlay = max(inlay, line(length(vec2((fract(pearl) - 0.5) * 6.2832 * r / 144.0, r - 34.8)) - 0.24, 0.035));
				inlay = max(inlay, line(length(vec2((fract(pearl) - 0.5) * 6.2832 * r / 144.0, r - 33.2)) - 0.24, 0.035));
				float arm = min(abs(flat_.x), abs(flat_.y));
				if (r < 32.4) {
					inlay = max(inlay, max(line(arm - 0.55, 0.05), line(arm, 0.02)));
					// Small crosses along them.
					float along = max(abs(flat_.x), abs(flat_.y));
					vec2 cell = vec2(arm, (fract(along / 1.4) - 0.5) * 1.4);
					inlay = max(inlay, line(abs(cell.x) + abs(cell.y) - 0.3, 0.028));
				}
				// Thin circles that meet, as a pair of compasses draws them.
				vec2 d = abs(flat_);
				if (r < 32.4 && arm > 0.55)
					inlay = max(inlay, max(line(length(d - vec2(16.5)) - 9.0, 0.035), max(line(length(d - vec2(16.5)) - 9.6, 0.02), line(length(d - vec2(16.5)) - 3.0, 0.03))));
			} else if (r > 37.0) {
				// The quadrants go on up the long steps, and the way in from the gate with them.
				float arm = min(abs(flat_.x), abs(flat_.y));
				vec2 cell = vec2(arm, (fract(r / 2.04 + 0.13) - 0.5) * 2.04);
				inlay = max(line(length(cell) - 0.42, 0.022), line(length(cell) - 0.12, 0.04));
			} else if (r < 5.2) {
				inlay = max(line(r - 4.3, 0.045), max(line(r - 4.05, 0.015), max(line(r - 1.5, 0.03), line(r - 0.25, 0.03))));
				float arm = min(abs(flat_.x), abs(flat_.y));
				inlay = max(inlay, r < 4.05 && r > 1.5 ? max(line(arm - 0.3, 0.018), line(arm - 0.36, 0.008)) : 0.0);
				float ray = (fract(a / 6.2832 * 32.0) - 0.5) * 6.2832 * r / 32.0;
				inlay = max(inlay, r < 1.5 && r > 0.25 ? line(ray, 0.02 * (1.6 - r)) : 0.0);
				vec2 d = abs(flat_) - vec2(2.05);
				inlay = max(inlay, r < 4.05 && arm > 0.36 ? max(line(length(d) - 0.72, 0.016), line(length(d) - 0.2, 0.014)) : 0.0);
			}
			leaf = max(leaf, inlay);
		}
	}
	stone *= mix(1.0, 0.72 + 0.6 * plate, laid * smoothstep(80.0, 20.0, far) * 0.8);
	float metal = clamp(leaf + (gray - 0.45) * 0.25 * step(0.02, leaf), 0.0, 1.0);
	vec3 color = mix(stone * (1.0 - joint * 0.7), gold * (0.75 + 0.5 * soft), metal);
	vec3 bent = normalize(n + bump * depth * mix(1.0, 0.3, metal));

	vec2 reaches = max(COLOR.gb, seen);
	if (shine < 0.05) { // The broken rock lies in beds, wine under garnet under rose.
		float bed = high * 0.42 + cloud(place * 0.22) * 1.6 + (gray - 0.5) * 0.8;
		float which = grain(vec3(floor(bed), 7.0, 1.0)).x;
		color = mix(color, color * mix(vec3(0.5, 0.45, 0.85), vec3(1.35, 1.7, 1.5), which), 0.75 * smoothstep(0.0, 0.25, fract(bed)) * smoothstep(1.0, 0.9, fract(bed)));
	}
	vec3 light = finale_light(place, bent, COLOR.r, reaches, 0.15);
	// What the beams don't reach is blue.
	light += vec3(0.05, 0.09, 0.3) * (1.0 - reaches.x) * COLOR.r * 1.5;
	light += beside_cross(place, bent) * COLOR.r * mix(0.6, 1.0, reaches.x) * 3.4;
	light += vec3(0.95, 0.6, 0.7) * laid * smoothstep(0.6, 0.2, n.y) * COLOR.r; // The front of a step is seen, not only its edge.
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	float facing_us = clamp(dot(bent, view), 0.0, 1.0);
	float polish = max(shine, metal * 0.8);
	vec3 smooth_ = normalize(n + bump * depth * 0.25 + (plate - 0.5) * 0.012 * vec3(1.0, 0.0, 0.7));
	vec3 bounced = reflect(-view, smooth_);
	float fresnel = mix(0.045, 1.0, pow(1.0 - clamp(dot(smooth_, view), 0.0, 1.0), 5.0));
	float cross_ = mirrored_cross(place, bounced, mix(0.4, 0.03, shine));
	vec3 mirror = cross_light * cross_ * cross_energy * 6.0 + mix(finale_ground.rgb * 0.6, finale_sky.rgb * 1.3, smoothstep(-0.1, 0.8, bounced.y));
	// The horizon's rose lies in the floor too.
	mirror += finale_key_b_color.rgb * 0.22 * smoothstep(0.35, 0.0, abs(bounced.y)) * smoothstep(-0.3, -1.0, bounced.z);
	float ran = passing_wave(place);
	ALBEDO = color * mix(1.0, 0.35, metal);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = mix(0.85, 0.3, polish);
	SPECULAR = 0.2;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = color * light * mix(1.0, 0.55, metal)
			+ mirror * mix(vec3(1.0, 0.8, 0.78) * mix(fresnel, 0.5 * fresnel + 0.02, 1.0 - shine), gold * 0.75, metal) * polish * COLOR.r
			+ (color * 2.2 + cross_light * 0.05 + gold * metal) * ran * COLOR.r * (0.4 + 0.6 * max(dot(bent, normalize(cross_at.xyz - place)), 0.0));
	// White dust lies on the way up, under the lower beam.
	float on_way = step(1.5, place.z) * smoothstep(50.0, 24.0, place.z) * laid * step(-0.5, high);
	float dust = (exp(-place.x * place.x * 0.42) + 0.22 * exp(-place.x * place.x * 0.05)) * on_way * max(n.y, 0.5);
	// The arms lay a pale pool on the floor below them, and an edge of white on rock that turns to them.
	vec2 plan = place.xz - cross_at.xz;
	float pool = (exp(-plan.y * plan.y / 60.0) * exp(-plan.x * plan.x / 1700.0) + 0.7 * exp(-dot(plan, plan) / 900.0)) * smoothstep(0.5, 1.0, n.y) * laid * step(high, 6.0);
	EMISSION += mix(cross_light, vec3(1.0, 0.6, 0.55), 0.5) * cross_energy * pool * (0.08 + 0.1 * soft) * COLOR.r * (1.0 - metal * 0.5);
	float edge = pow(abs(1.0 - facing_us), 2.5) * smoothstep(-0.2, 0.6, dot(bent, normalize(cross_at.xyz - place))) * (1.0 - laid) * (1.0 - shine);
	EMISSION += cross_light * cross_energy * edge * COLOR.r * reaches.x * 0.5 / (1.0 + dot(plan, plan) * 0.0002);
	EMISSION += cross_light * cross_energy * dust * (0.13 + 0.12 * soft + 0.3 * step(0.86, grain(floor(place * 190.0)).x) * clamp(1.4 - far * 0.35, 0.0, 1.0)) * (1.0 - metal * 0.4);
}
