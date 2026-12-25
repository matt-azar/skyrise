shader_type spatial;
// Mercury's stone, lapis, silver and gold. The points' colors choose, as tools/finale/land/d88.py says.
render_mode ambient_light_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "d88_mirror.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"

uniform sampler2D rock_color : source_color, hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 stone : source_color = vec3(0.66, 0.77, 0.69);
uniform vec3 lapis : source_color = vec3(0.055, 0.11, 0.42);
uniform vec3 silver : source_color = vec3(0.80, 0.84, 0.90);
uniform vec3 gold : source_color = vec3(1.0, 0.73, 0.30);
// 0: colored by its points. 1: the shared gate, where alpha is gold on lapis. 2: a figure, all of `whole`.
uniform int reads = 0;
uniform vec2 whole = vec2(1.0, 0.0); // Metal, and gold.
uniform bool carved = false; // People, who have the marks of the tools on them.
uniform bool shore = false; // Has the circles inlaid in its floor.
uniform bool cut_by_water = false; // Only what stands above the pond is drawn.
uniform bool loose = false; // It moves, so its texture must not hang in the world.
uniform vec3 glow : source_color = vec3(0.0);

varying float raised_; // How raised or hollow the carving is.
varying vec3 carved_facing;
varying vec3 place;
varying vec3 facing;
varying vec3 grain_at;
varying flat float copy;

vec3 three(sampler2D from, vec3 p, vec3 w) {
	return texture(from, p.zy).rgb * w.x + texture(from, p.xz).rgb * w.y + texture(from, p.xy).rgb * w.z;
}

void vertex() {
	bool is_copy = d88_is_copy(MODEL_MATRIX);
	copy = is_copy ? 1.0 : 0.0;
	raised_ = figure_open(NORMAL, UV2, CUSTOM0.xy).w;
	carved_facing = NORMAL;
	place = d88_upright((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, is_copy);
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	facing.y *= is_copy ? -1.0 : 1.0;
	grain_at = loose ? VERTEX : place;
}

float star(vec2 p, float r, float px) {
	float a = atan(p.x, p.y);
	float edge = r * mix(0.36, 1.0, pow(abs(cos(a * 4.0)), 5.0));
	return smoothstep(px, -px, length(p) - edge);
}

// Gold inlaid in the pale floor: circles about the pond, small circles that ride on them, and stars.
float inlay(vec3 at, out float dark) {
	float r = length(at.xz);
	float turn = atan(at.x, -at.z);
	float px = fwidth(r) + 0.0008;
	float made = 0.0;
	float rings[8] = {19.42, 19.5, 20.05, 21.55, 21.63, 23.7, 23.78, 25.3};
	for (int i = 0; i < 8; i++) {
		made = max(made, d88_line(r - rings[i], i == 2 || i == 7 ? 0.007 : 0.014, px));
	}
	// Little circles ride on the wide band, one behind each second column, with a circle inside each.
	float n = 48.0;
	float cell = (fract(turn / TAU * n) - 0.5) / n * TAU;
	vec2 q = vec2(cell * 20.8, r - 20.8);
	float o = length(q);
	made = max(made, d88_line(o - 0.62, 0.011, px));
	made = max(made, d88_line(o - 0.5, 0.005, px));
	made = max(made, star(q, 0.3, px));
	made = max(made, d88_line(o - 0.36, 0.005, px));
	made = max(made, smoothstep(px, -px, length(vec2((abs(cell) - PI / n) * 20.8, r - 20.8)) - 0.05));
	dark = smoothstep(px, -px, o - 0.5) * (1.0 - smoothstep(px, -px, o - 0.355) * 0.0);
	// Rays on the outer band, long and short.
	float m = 192.0;
	float ray = (fract(turn / TAU * m) - 0.5) / m * TAU * r;
	float long_ = mod(floor(turn / TAU * m), 4.0) == 0.0 ? 1.75 : 0.7;
	float along = (r - 21.75) / long_;
	made = max(made, d88_line(ray, 0.022 * clamp(1.0 - along, 0.0, 1.0), px) * step(0.0, along) * step(along, 1.0));
	// Dots before the wall.
	float k = 288.0;
	vec2 dot_ = vec2((fract(turn / TAU * k) - 0.5) / k * TAU * r, r - 24.0);
	made = max(made, smoothstep(px, -px, length(dot_) - 0.035));
	float k2 = 96.0;
	vec2 s = vec2((fract(turn / TAU * k2) - 0.5) / k2 * TAU * r, r - 24.65);
	made = max(made, star(s, 0.17, px));
	return made;
}

void fragment() {
	if (cut_by_water && place.y < water) {
		discard;
	}
	vec3 eye = d88_upright(CAMERA_POSITION_WORLD, copy > 0.5);
	vec3 n = normalize(facing) * (FRONT_FACING ? 1.0 : 1.0);
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	float open = COLOR.r;
	float seen = COLOR.g;
	vec2 kind = COLOR.ab;
	if (reads == 1) {
		kind = vec2(COLOR.a, step(COLOR.a, 0.5) + COLOR.a);
		kind.y = 1.0;
		seen = max(COLOR.g, 0.4);
	} else if (reads == 2) {
		kind = whole;
		seen = 1.0;
	}
	float r_ = length(place.xz);
	float drawn = 0.0;
	if (reads == 0 && !loose && !shore && r_ > 26.56 && place.y > water + 1.12 && place.y < water + 8.6) {
		// Inside the niches, where the points lie too far apart to draw a clean edge.
		float turn = atan(place.x, -place.z);
		float high = place.y - water - 0.5;
		if (abs(turn) < 0.1963) {
			vec2 q = vec2(turn * 26.35, high - 4.9);
			if (r_ > 26.95 && abs(q.x) < 2.75) {
				float fan = atan(abs(q.x), max(q.y, 0.001));
				kind = q.y < 0.0 ? vec2(0.0, 1.0) : vec2(1.0, smoothstep(-0.25, -0.45, cos(fan * 26.0)));
			}
		} else if (high < 4.75) {
			float x = (fract(turn / TAU * 48.0 + 0.5) - 0.5) / 48.0 * TAU * 26.35;
			if (abs(x) < 1.36 && r_ > 26.68 && abs(high - 3.3) > 0.045) {
				kind = high < 3.3 ? vec2(0.0, 1.0) : vec2(1.0, 0.0);
				// In every second niche, how Mercury goes: a circle carried on a circle.
				float bay = floor(turn / TAU * 48.0 + 0.5);
				vec2 q = vec2(x * 1.1, high - 1.98);
				float px = fwidth(high) + 0.0008;
				if (mod(bay, 2.0) < 0.5 && length(q) < 1.2 && r_ > 27.0) {
					float o = length(q);
					vec2 hub = vec2(sin(bay * 0.83), cos(bay * 0.83)) * 0.58;
					float small = length(q - hub);
					drawn = max(max(d88_line(o - 0.96, 0.017, px), d88_line(o - 0.90, 0.006, px)), max(d88_line(o - 0.58, 0.012, px), d88_line(small - 0.24, 0.010, px)));
					vec2 planet = q - hub - vec2(sin(bay * 2.9), cos(bay * 2.9)) * 0.24;
					drawn = max(drawn, smoothstep(px, -px, length(planet) - 0.055));
					drawn = max(drawn, smoothstep(px, -px, o - 0.075));
					float ray = abs(fract(atan(q.x, q.y) / TAU * 24.0) - 0.5) / 24.0 * TAU * o;
					drawn = max(drawn, d88_line(ray, 0.028 * clamp(1.0 - (o - 0.12) / 0.26, 0.0, 1.0), px) * step(0.12, o) * step(o, 0.38));
					float outer = abs(fract(atan(q.x, q.y) / TAU * 48.0) - 0.5) / 48.0 * TAU * o;
					drawn = max(drawn, d88_line(outer, 0.03 * clamp(1.0 - (o - 0.98) / 0.2, 0.0, 1.0), px) * step(0.98, o));
				}
			}
		}
	}
	float tongue = length(place.xz - vec2(0.0, 17.7));
	if (shore && tongue < 1.75 && place.y < water + 0.3 && r_ < 18.3) {
		kind = vec2(step(1.425, tongue));
	}
	float metal = smoothstep(0.35, 0.65, kind.x);
	float second = smoothstep(0.35, 0.65, kind.y);
	vec3 p = grain_at;
	vec3 near = three(rock_color, p * 0.45, w);
	vec3 far = three(rock_color, p.zxy * 0.11 + 0.37, w.zxy);
	float grain = dot(near, vec3(0.333));
	float cloud = dot(far, vec3(0.333));

	// Stone: pale, with cooler and warmer drifts and joints between the slabs of the floor.
	vec3 ground = stone * mix(0.72, 1.12, smoothstep(0.35, 0.95, grain * 0.6 + cloud * 0.4)) * mix(vec3(0.86, 0.97, 1.04), vec3(1.05, 1.0, 0.92), cloud);
	// Veins, silver and darker green.
	float thread = abs(three(rock_color, p.yzx * 0.19 + near * 0.05, w.yzx).g - 0.62 - 0.12 * cloud);
	ground *= 1.0 - 0.45 * smoothstep(0.035, 0.0, thread);
	float inlaid = 0.0;
	if (shore) {
		float up = smoothstep(0.9, 0.97, n.y);
		if (up > 0.0) {
			float r = length(place.xz);
			float px = fwidth(r) + 0.001;
			float turn = atan(place.x, -place.z);
			float slabs = 48.0;
			float joint = d88_line((fract(turn / TAU * slabs + 0.5) - 0.5) / slabs * TAU * r, 0.004, px) * step(r, 21.5);
			joint = max(joint, d88_line((fract(turn / TAU * slabs) - 0.5) / slabs * TAU * r, 0.004, px) * step(21.6, r));
			vec3 own = d88_chance(vec2(floor(turn / TAU * slabs + (r > 21.55 ? 0.0 : 0.5)), floor(r > 21.55 ? 5.0 : r > 19.2 ? 1.0 : r * 2.0)));
			ground *= mix(1.0, 0.62, joint * up) * mix(1.0, 0.86 + 0.22 * own.x, up);
			if (tongue < 1.43 && r < 17.95) {
				inlaid = max(max(d88_line(tongue - 1.3, 0.008, px), d88_line(tongue - 1.24, 0.004, px)), star(place.xz - vec2(0.0, 18.35), 0.24, px)) * up;
				float ray = (fract(atan(place.x, place.z - 17.7) / TAU * 48.0) - 0.5) / 48.0 * TAU * tongue;
				inlaid = max(inlaid, d88_line(ray, 0.012 * clamp((tongue - 0.95) / 0.27, 0.0, 1.0), px) * step(0.95, tongue) * step(tongue, 1.24) * up);
			} else if (r < 3.25) { // The island, with the circles of a small heaven.
				for (int i = 0; i < 6; i++) {
					inlaid = max(inlaid, d88_line(r - 3.12 + 0.36 * float(i) * (1.0 + 0.08 * float(i)), i % 2 == 0 ? 0.014 : 0.006, px) * up);
				}
				float ray = (fract(turn / TAU * 32.0) - 0.5) / 32.0 * TAU * r;
				inlaid = max(inlaid, d88_line(ray, 0.03 * clamp((2.7 - r) / 1.6, 0.0, 1.0), px) * step(r, 2.7) * up);
			} else if (place.y > water + 0.45) {
				float dark;
				inlaid = inlay(place, dark) * up;
				ground = mix(ground, lapis * mix(0.6, 1.5, grain), dark * 0.9 * up);
			}
		}
	}
	// Lapis: clouds, pale drifts, and small painted stars.
	vec3 blue = lapis * mix(0.35, 1.7, smoothstep(0.45, 0.9, cloud * 0.5 + grain * 0.5));
	vec2 wall = loose ? p.xy : vec2(atan(place.x, -place.z) * 27.0, place.y);
	if (reads != 1 && !loose && abs(n.y) < 0.75) {
		vec2 g = wall / 0.34 + vec2(floor(wall.y / 0.34) * 0.5, 0.0);
		vec3 own = d88_chance(floor(g) + 7.0);
		vec2 q = (fract(g) - 0.5) * 0.34 - (own.xy - 0.5) * 0.12;
		float px = fwidth(wall.y) + 0.0006;
		blue = mix(blue, gold * 1.1, star(q, 0.022 + 0.03 * own.z * own.z, px) * 0.9);
	}
	// Leaf: squares that lie a little differently, laps, and red clay where it is rubbed.
	vec2 flat_ = (w.x > w.y && w.x > w.z ? p.zy : w.y > w.z ? p.xz : p.xy) / (reads == 2 ? 0.075 : 0.13);
	flat_.x += floor(flat_.y) * 0.37;
	vec3 lie = d88_chance(floor(flat_));
	vec2 on = fract(flat_);
	float soft = clamp(1.4 - (fwidth(flat_.x) + fwidth(flat_.y)) * 2.0, 0.0, 1.0);
	lie = mix(vec3(0.5), lie, soft);
	float lap = smoothstep(0.06, 0.0, min(on.x, on.y)) * soft;
	vec3 leaf = mix(silver, gold, second) * mix(vec3(1.0), vec3(mix(0.86, 1.1, lie.x)), reads == 2 ? 0.4 : 1.0);
	float rubbed = smoothstep(0.6, 0.95, lap * 0.45 + lie.z * 0.3 + (1.0 - grain) * 0.4) * 0.35;
	leaf = mix(leaf, mix(vec3(0.10, 0.12, 0.17), vec3(0.32, 0.08, 0.03), second), rubbed);

	inlaid = max(inlaid, drawn);
	metal = max(metal, inlaid);
	leaf = mix(leaf, gold, inlaid);
	vec3 color = mix(mix(ground, blue, second * (1.0 - inlaid)), leaf, metal);
	vec2 bump_x = texture(rock_normal, p.zy * 0.45).xy * 2.0 - 1.0;
	vec2 bump_y = texture(rock_normal, p.xz * 0.45).xy * 2.0 - 1.0;
	vec2 bump_z = texture(rock_normal, p.xy * 0.45).xy * 2.0 - 1.0;
	vec3 bump = vec3(0.0, bump_x.y, bump_x.x) * w.x + vec3(bump_y.x, 0.0, bump_y.y) * w.y + vec3(bump_z.x, bump_z.y, 0.0) * w.z;
	vec3 bent = normalize(n + bump * 0.25 + (lie - 0.5) * (reads == 2 ? 0.07 : 0.16) * metal * (1.0 - inlaid * 0.85));
	vec3 view = normalize(eye - place);
	if (dot(bent, view) < 0.0 && !FRONT_FACING) {
		bent = -bent;
	}
	if (carved) { // The chisel's marks, and tarnish in the folds.
		vec3 cut = normalize(carved_facing);
		float polish_ = 1.0;
		float metal_ = metal;
		color = figure_carving(color, 0.2, open, raised_, grain_at, vec3(0.0, 1.0, 0.0), distance(eye, place), 0.0, cut, polish_, metal_);
		cut = mat3(MODEL_MATRIX) * (cut - normalize(carved_facing)) / length(MODEL_MATRIX[0]);
		cut.y *= copy > 0.5 ? -1.0 : 1.0;
		bent = normalize(bent + cut);
	}
	vec3 light = finale_light(place, bent, open, vec2(seen, open), 0.12);
	vec3 back = reflect(-view, bent);
	vec3 mirrored = d88_around(back);
	float edge = pow(1.0 - clamp(dot(bent, view), 0.0, 1.0), 4.0);
	vec3 way_a = normalize(finale_key_a.xyz - place);
	vec3 way_b = normalize(finale_key_b.xyz - place);
	float spot = pow(max(dot(bent, normalize(view + way_a)), 0.0), mix(70.0, 22.0, metal)) * seen;
	float low = pow(max(dot(bent, normalize(view + way_b)), 0.0), 18.0) * open * clamp(1.0 - distance(finale_key_b.xyz, place) / max(finale_key_b.w, 0.01), 0.0, 1.0);
	float dim = mix(1.0, open * open, 0.85);
	if (shore && n.y > 0.9) { // Polished, so the hall stands in it.
		vec3 still = reflect(-view, normalize(n + bump * 0.02));
		float glance = 0.09 + 0.75 * pow(1.0 - clamp(view.y, 0.0, 1.0), 3.0);
		mirrored = d88_hall(place, still, 0.12 + 0.02 * distance(eye, place)) * glance / (0.13 + edge * 0.6);
		light *= 0.8 - glance * 0.5;
	}
	vec3 polished = color * light + mirrored * ((shore ? 0.13 : 0.06) + edge * 0.6) * dim * mix(1.0, 0.35, second) + finale_key_a_color.rgb * spot * 0.05;
	vec3 shining = color * (light * 0.45 + mirrored * 1.45 * dim + finale_key_a_color.rgb * spot * 0.7 + finale_key_b_color.rgb * low * 0.5);
	ALBEDO = color * 0.4;
	METALLIC = metal * 0.6;
	ROUGHNESS = 0.45;
	SPECULAR = 0.2;
	NORMAL = normalize((VIEW_MATRIX * vec4(copy > 0.5 ? bent * vec3(1.0, -1.0, 1.0) : bent, 0.0)).xyz);
	EMISSION = mix(polished, shining, metal) + glow * color * open;
}
