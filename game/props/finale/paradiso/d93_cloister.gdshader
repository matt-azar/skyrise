shader_type spatial;
// The cloister. What is gold, lapis or stone follows from where a point lies in its bay, so
// 36 bays need one mesh of each kind. Points are across, up and out from the middle of the hall.
render_mode ambient_light_disabled;
#include "d93_light.gdshaderinc"
#include "res://game/finale/finale_sides.gdshaderinc"

uniform sampler2DArray strips : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int kind = 0; // 0 arcade, 1 portal, 2 vault, 3 to 6 a wall: with a niche, a window, a cell or the door
uniform vec3 stone_tint : source_color = vec3(0.93, 0.87, 0.76);

const float BAY = 0.17453293;
const float ARCADE = 21.85;
const float WALL = 25.35;

varying vec3 at;
varying vec3 facing;
varying vec3 world_at;
varying vec3 turned; // Which way the bay's own X points. MODEL_MATRIX is another one in fragment().
varying float gilt;

void vertex() {
	at = VERTEX;
	facing = NORMAL;
	turned = normalize(mat3(MODEL_MATRIX) * vec3(1.0, 0.0, 0.0));
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float near_to(float x, float middle, float half_) {
	float soft = max(fwidth(x), 0.002);
	return 1.0 - smoothstep(half_ - soft, half_ + soft, abs(x - middle));
}

void fragment() {
	vec3 n = normalize(facing);
	float r = at.z; // The pieces are flat, not bent.
	float a = at.x / at.z;
	float u = at.x;
	float y = at.y;
	vec3 w = pow(abs(normalize(d93_turned(n, turned))), vec3(4.0));
	w = sides_that_count(w);
	vec3 stone = three(stone_color, world_at * 0.33, w);
	stone = d93_ivory(stone);
	vec3 bump = three(stone_normal, world_at * 0.45, w) * 2.0 - 1.0;
	float cloud = d93_cloud(world_at * 1.1) * 0.6 + d93_cloud(world_at * 6.1) * 0.4;
	float gold = 0.0;
	float lapis = 0.0;
	vec4 cut = vec4(0.5, 0.5, 0.85, 0.0);
	vec3 side = vec3(1.0, 0.0, 0.0); // The way along a frieze, and across it.
	vec3 rise = vec3(0.0, 1.0, 0.0);
	float cut_deep = 0.0;
	float calm = 0.0; // On bare walls: how open it is far from anything carved.
	if (kind == 2) {
		if (n.y > 0.35 && y > 4.45) { // The roof.
			float lie = (r - 20.95) / 1.75;
			cut = texture(strips, vec3(a / BAY * 1.0 * 0.66667 + 0.5, lie, 9.0));
			cut_deep = 1.0;
			rise = vec3(0.0, 0.0, 1.0);
			gold = 1.0;
		} else {
			float middle = (ARCADE + WALL) * 0.5;
			float half_ = (WALL - ARCADE) * 0.5 + 0.05;
			float barrel = (length(vec2(r - middle, (y - 2.9) * 1.32)) - half_) * 0.85;
			float wide = 1.62 * r / 23.6;
			float crossed = (length(vec2(u, (y - 2.9) * (wide / 1.32))) - wide) * 0.85;
			float edge = r * BAY * 0.5 - abs(u);
			float rib = max(near_to(barrel - crossed, 0.0, 0.085) * step(2.95, y), step(edge, 0.12));
			float boss = 1.0 - smoothstep(0.22, 0.24, length(vec2(u, r - middle)));
			gold = max(rib, boss);
			lapis = 1.0 - gold;
			// Stars on each of the four fields.
			vec2 lie = abs(n.x) > abs(n.z) ? vec2(r, u + sign(n.x) * (y - 2.9)) : vec2(u, (r - middle) + sign(n.z) * (y - 2.9) * 0.9);
			cut = texture(strips, vec3(lie.x / 6.4 + (lie.x > 10.0 ? 0.37 : 0.0), lie.y / 1.6 + 0.5, 10.0));
			float line = near_to(barrel - crossed, 0.0, 0.17) - near_to(barrel - crossed, 0.0, 0.13);
			cut.a = max(cut.a, line * step(2.95, y));
			gold = max(gold, cut.a * smoothstep(0.88, 0.68, cloud));
			cut_deep = 0.4 * lapis;
		}
	} else if (kind >= 3) {
		bool inside = r < WALL + 0.02 && n.z < -0.5;
		float edge = r * BAY * 0.5 - abs(u);
		float post = length(vec2(edge, r - WALL + 0.03));
		float arch = kind == 3 ? 0.87 : kind == 4 ? 1.37 : kind == 5 ? 1.02 : 1.72; // The widest roll of the opening.
		float from = kind == 3 ? 2.2 : kind == 4 ? 2.3 : kind == 5 ? 1.55 : 1.7;
		float ring = y > from ? length(vec2(u, y - from)) : abs(u);
		if (inside) {
			// A border under the vault, and a net of fine lines below it.
			if (y > 2.62 && y < 3.0) {
				cut = texture(strips, vec3(a / BAY * 3.0, 1.0 - (y - 2.62) / 0.38, 7.0));
				cut_deep = 0.9;
				lapis = 1.0 - cut.a;
				gold = cut.a;
			}
			vec2 net = vec2(u + y - 0.1, u - y + 0.1) / 0.34;
			vec2 far = abs(fract(net) - 0.5);
			float clear = clamp(1.6 - fwidth(net.x) * 9.0, 0.0, 1.0);
			vec2 in_ = fract(net) - 0.5;
			float flower = 1.0 - smoothstep(0.06, 0.09, length(in_) * (1.0 + 0.35 * cos(4.0 * atan(in_.x, in_.y))));
			float lines_ = smoothstep(0.478, 0.490, max(far.x, far.y));
			float field = step(0.62, y) * step(y, 2.58) + step(3.0, y);
			gold = max(gold, field * clear * max(lines_ * 0.8, flower));
			float around_it = step(ring, arch + 0.05) * step(kind == 4 ? 0.6 : 0.5, y); // The opening is laid over both.
			gold *= 1.0 - around_it;
			lapis *= 1.0 - around_it;
			cut_deep *= 1.0 - around_it;
		}
		gold = max(gold, near_to(y, 0.34, 0.045) * step(r, WALL));
		gold = max(gold, near_to(ring, arch, 0.045) * step(abs(r - WALL), 0.10) * step(0.36, y));
		if (kind == 3) {
			gold = max(gold, near_to(ring, 0.79, 0.095) * step(0.62, y) * step(abs(r - WALL), 0.09));
		} else if (kind >= 5) {
			float inner = kind == 5 ? 0.86 : 1.55;
			gold = max(gold, near_to(ring, inner, 0.065) * step(abs(r - WALL), 0.09));
			lapis = max(lapis * (1.0 - gold), near_to(ring, (inner + arch) * 0.5, (arch - inner) * 0.5 - 0.05) * step(abs(r - WALL), 0.05) * (1.0 - gold));
		} else {
			float middle = (WALL + 26.2) * 0.5;
			float mid = length(vec2(u, r - middle));
			gold = max(gold, step(mid, 0.24) * (step(1.66, y) * step(y, 2.0) + step(0.72, y) * step(y, 0.91)));
			lapis = max(lapis, step(mid, 0.14) * step(0.91, y) * step(y, 1.66));
			gold = max(gold, near_to(length(vec2(u, y - 2.93)), 0.435, 0.04) * step(abs(r - middle), 0.18));
			float small = y > 1.95 ? length(vec2(abs(u) - 0.665, y - 1.95)) : 9.0;
			gold = max(gold, near_to(small, 0.60, 0.035) * step(abs(r - middle), 0.18) * step(0.125, abs(r - middle)));
		}
		float shaft = step(post, 0.30) * step(r, WALL - 0.012);
		if (inside) {
			calm = 0.88 * smoothstep(0.0, 0.45, min(min(ring - arch - 0.05, post - 0.2), min(y - 0.38, 4.4 - y)));
		} else if (r > 26.3) {
			calm = 0.62 * smoothstep(0.0, 0.7, min(1.5 - abs(u), y));
			calm = abs(u) > 1.4 ? 0.62 * smoothstep(0.0, 0.7, min(y, min(28.2 - r, r - 25.9))) : calm;
		}
		if (shaft > 0.5) { // The shaft between two bays.
			gold = step(2.55, y) * step(y, 2.95) + step(0.30, y) * step(y, 0.60) * step(post, 0.2);
			lapis = 0.0;
			cut_deep = 0.0;
			float wound = abs(fract(atan(edge * sign(u), WALL - r) / 6.2831853 * 2.0 + y * 1.6) - 0.5);
			gold = max(gold, smoothstep(0.40, 0.43, wound) * step(0.62, y) * step(y, 2.55) * step(post, 0.13) * smoothstep(0.85, 0.65, cloud));
		}
		gold = clamp(gold, 0.0, 1.0);
		// The hollow behind a figure is lapis, under a gold shell.
		if (kind == 3 && r > WALL + 0.04 && r < 25.99 && y > 0.60 && ring < 0.735 && n.y < 0.7) {
			float shell = cos(atan(u, y - 2.12) * 15.0);
			float rays = step(2.2, y) * smoothstep(0.35, 0.70, shell);
			cut = texture(strips, vec3(atan(u, WALL + 0.3 - r) * 0.28 + 0.2, 1.0 - y / 1.6, 10.0));
			gold = max(rays, cut.a * step(y, 2.2) * 0.9);
			lapis = 1.0 - gold;
		}
		if (kind == 5 && r > 26.05) { // In the hermit's cell the walls are bare, but for a vine and a few stars.
			float side_ = 1.55 - abs(u);
			float back = 28.25 - r;
			calm = -0.80 * (1.0 - 0.40 * exp(-max(back, 0.0) * 3.5) * step(abs(n.z), 0.7)) * (1.0 - 0.40 * exp(-max(side_, 0.0) * 3.5) * step(abs(n.x), 0.7)) * (1.0 - 0.45 * exp(-y * 4.0) * step(n.y, 0.7));
			calm *= mix(0.55, 1.0, step(length(vec2(u, y - 1.95)), 0.40) * step(28.0, r) + smoothstep(2.6, 0.4, r - 26.0));
			cut = texture(strips, vec3((abs(n.x) > 0.6 ? r : u) / 6.4, 1.0 - y / 1.6, 10.0));
			lapis = 0.0;
			gold = cut.a * smoothstep(1.6, 2.2, y) * smoothstep(0.75, 0.55, cloud) + near_to(length(vec2(u, y - 1.95)), 0.34, 0.05) * step(28.0, r);
			if (y > 1.02 && y < 1.34 && length(vec2(u, y - 1.95)) > 0.45 && n.y < 0.7) {
				cut = texture(strips, vec3((abs(n.x) > 0.6 ? r : u) / 1.28, 1.0 - (y - 1.02) / 0.32, 2.0));
				gold = cut.a * smoothstep(0.95, 0.7, cloud);
				cut_deep = 0.7;
			}
			gold = min(gold, 1.0);
		}
		if (kind == 3 && r < WALL + 0.72 && y > 0.12 && y < 0.625 && n.z < 0.2) { // What the figure stands on: a small night sky on a gilded shell.
			vec2 from_ = vec2(u, (r - WALL - 0.1) * 1.65);
			float far = length(from_);
			if (n.y > 0.6) {
				cut = texture(strips, vec3(u / 6.4 + 0.21, (r - WALL) / 1.6, 10.0));
				gold = max(max(near_to(far, 0.80, 0.030), step(0.845, far)), cut.a);
				lapis = 1.0 - gold;
			} else if (r < WALL - 0.085 && abs(u) < 0.88) {
				float rays = 0.5 + 0.5 * cos(atan(from_.x, -from_.y) * 26.0);
				gold = y > 0.49 ? 1.0 : smoothstep(0.35, 0.55, rays);
				lapis = 1.0 - gold;
				cut_deep = 0.0;
			}
		}
	} else {
		float pair = kind == 0 ? abs(u) - 0.80 : u;
		float spring = kind == 0 ? 2.17 : 2.35;
		float ring = y > spring ? length(vec2(pair, y - spring)) : 9.0;
		float from = kind == 0 ? 0.655 : 1.36;
		float to = kind == 0 ? 0.80 : 1.565;
		float face = min(abs(r - 21.2), abs(r - ARCADE));
		gold = step(from + 0.004, ring) * step(ring, to) * step(face, 0.13);
		float low = kind == 0 ? 1.85 : 2.03;
		float foot = kind == 0 ? 0.725 : 0.17;
		float near_in = abs(r - 21.36);
		float near_out = abs(r - 21.69);
		float post = kind == 0 ? length(vec2(u, min(near_in, near_out))) : length(vec2(abs(u) - 1.44, min(min(abs(r - 21.30), abs(r - 21.53)), abs(r - 21.75))));
		float side_post = kind == 0 ? length(vec2(abs(u) - 1.49, min(abs(r - 21.30), abs(r - 21.75)))) : 9.0;
		// The pier stands close behind a side column, but the slab on its capital is wider.
		float on_post = max(step(post, 0.17), step(side_post, y > spring - 0.06 ? 0.17 : 0.112)) * step(kind == 0 ? 0.556 : 0.02, y);
		gold = max(gold, on_post * step(low, y) * step(y, spring + 0.005));
		gold = max(gold, on_post * step(y, foot));
		// The pair in the middle is turned from lapis.
		lapis = step(post, 0.105) * step(foot, y) * step(y, low);
		if (lapis > 0.5) { // Gold is wound round it.
			float axis = kind == 0 ? (near_in < near_out ? 21.36 : 21.69) : (r < 21.415 ? 21.30 : r < 21.64 ? 21.53 : 21.75);
			float wound = abs(fract(atan(kind == 0 ? u : (abs(u) - 1.44) * sign(u), r - axis) / 6.2831853 + y * 1.9) - 0.5);
			gold = max(gold, smoothstep(0.42, 0.45, wound) * smoothstep(0.9, 0.7, cloud));
			lapis = 1.0 - gold;
		}
		if (kind == 0 && y > 2.6) {
			float flower = length(vec2(u, y - 3.36));
			gold = max(gold, step(0.33, flower) * step(flower, 0.45) * step(face, 0.1));
			if (flower < 0.33) { // The flower is gilded all through.
				gold = 1.0;
				calm = 0.30;
			}
			float small = length(vec2(abs(u) - 1.05, y - 3.72));
			gold = max(gold, max(step(small, 0.092), step(abs(small - 0.15), 0.028)));
			lapis = max(lapis, step(small, 0.13) * step(0.092, small));
		}
		if (y > 2.0 && y < 4.03 && abs(n.z) > 0.6 && gold < 0.5 && lapis < 0.5 && face < 0.03) { // Between the arches, thin gold leaves on the bare stone.
			cut = texture(strips, vec3(a / BAY * 0.75 + 0.25, 1.0 - (y - 2.36) / 1.7, 2.0));
			float clear = step(to + 0.03, ring) * step(2.45, y);
			cut_deep = 0.55 * clear;
			gold = max(gold, cut.a * smoothstep(0.95, 0.75, cloud) * clear);
			lapis = max(lapis, clear * (1.0 - gold) * smoothstep(0.98, 0.86, cloud));
		}
		gold = max(gold, step(4.03, y) * step(y, 4.18));
		float between = step(4.18, y) * step(y, 4.40);
		float tooth = step(face, 0.02) + step(21.2, r) * step(r, ARCADE);
		lapis = max(lapis, between * step(0.5, tooth));
		gold = max(gold * (1.0 - between), between * (1.0 - step(0.5, tooth)));
		gold = max(gold, step(4.40, y));
		if (gold < 0.5 && lapis < 0.5 && y > foot && y < 4.0 && abs(n.z) < 0.5) { // Inside the arches a net of gold with a border, as on the wall.
			float along = y > spring ? spring + atan(y - spring, abs(pair)) * from : y;
			float across_ = r - 21.525;
			vec2 net = vec2(along + across_, along - across_) / 0.17;
			vec2 in_ = fract(net) - 0.5;
			float clear_ = clamp(1.6 - fwidth(net.x) * 6.0, 0.0, 1.0);
			float star = 1.0 - smoothstep(0.10, 0.15, length(in_) * (1.0 + 0.35 * cos(4.0 * atan(in_.x, in_.y))));
			float field = step(abs(across_), 0.185);
			gold = max(near_to(abs(across_), 0.205, 0.010), field * clear_ * max(star, smoothstep(0.455, 0.475, max(abs(in_.x), abs(in_.y))) * 0.9)) * smoothstep(0.95, 0.75, cloud);
		} else if (gold < 0.5 && lapis < 0.5 && y > 0.62 && y < 2.36 && face < 0.02) { // The piers in a thin gold frame.
			float half_ = r * BAY * 0.5 - abs(u);
			float edge_ = min(half_ < 0.0 ? 0.0 : 9.0, min(y - 0.70, 2.28 - y));
			gold = max(near_to(half_, kind == 0 ? 0.14 : 0.13, 0.010), 0.0) * step(0.0, edge_) + near_to(edge_, 0.0, 0.010) * step(half_, 0.145);
			gold *= smoothstep(0.95, 0.75, cloud);
		}
		if (kind == 0 && y < 0.46) {
			float petal = length(vec2(mod(abs(u) - 0.80 + 0.19, 0.38) - 0.19, y - 0.285));
			float panel = step(abs(abs(u) - 0.80), 0.60) * step(abs(y - 0.285), 0.11) * step(0.02, face);
			gold = max(gold, step(petal, 0.09) * panel);
			lapis = panel * (1.0 - gold);
		}
	}
	vec2 flat_ = w.x > w.y && w.x > w.z ? world_at.zy : w.y > w.z ? world_at.xz : world_at.xy;
	vec2 tilt;
	vec3 leaf = d93_leaf(flat_, 0.11, 0.55, cloud * 0.8 + (COLOR.r - 0.75) * 0.45, tilt);
	vec3 blue = mix(vec3(0.016, 0.040, 0.20), vec3(0.045, 0.12, 0.46), smoothstep(0.3, 0.75, cloud)) * mix(0.75, 1.2, stone.g);
	vec3 color = stone * stone_tint * mix(0.84, 1.08, cloud);
	color = mix(color, blue, lapis);
	color = mix(color, leaf, gold);
	vec2 slope = (cut.rg - 0.5) / 0.30 * cut_deep;
	vec3 bent = n + bump * 0.18 * (1.0 - gold) * vec3(1.0, 1.0, 1.0) * 0.5 + (side * slope.x - rise * slope.y) + vec3(tilt.x, tilt.y, tilt.x) * 0.09 * gold;
	vec3 world = normalize(d93_turned(normalize(bent), turned));
	vec3 view = normalize(CAMERA_POSITION_WORLD - world_at);
	float open = (calm < 0.0 ? -calm : max(COLOR.r, calm)) * mix(1.0, cut.b * 1.15, cut_deep * 0.8);
	// Under the vault the light comes in from the garth, along the ground.
	float under = step(20.9, r) * smoothstep(ARCADE - 0.2, ARCADE + 1.2, r) * step(y, 4.4) * step(r, WALL + 0.9);
	if (n.y > 0.35 && y > 4.4) {
		under = 0.0;
	}
	open *= mix(1.0, 0.72, under);
	float rim = pow(1.0 - clamp(dot(world, view), 0.0, 1.0), 4.0);
	vec3 around = d93_around(world, open);
	around += vec3(0.62, 0.46, 0.24) * under * open * clamp(0.55 - world.y * 0.55, 0.0, 1.0); // From the bright floor.
	vec3 seen = d93_mirror(reflect(-view, world), 0.3) * mix(1.0, 0.55, under);
	ALBEDO = color * mix(1.0, 0.55, gold);
	NORMAL = normalize((VIEW_MATRIX * vec4(world, 0.0)).xyz);
	gilt = gold;
	EMISSION = color * around * mix(1.0, 0.5, gold) + seen * mix(vec3(0.015 + 0.07 * rim), leaf * 0.60, gold) * open * open;
	ROUGHNESS = 0.6;
}

#include "d93_sun.gdshaderinc"
