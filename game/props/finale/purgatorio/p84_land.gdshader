shader_type spatial;
// Weathered marble in sloping beds, and the dust of it. Where the paint is 0 lies dust and dry earth.
// With `drawn` the dust holds the tower: a row of windows for each level, let into the dust like embers.
#include "p84.gdshaderinc"
#include "res://game/finale/finale_sides.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 second_tint : source_color = vec4(1.0);
uniform float meters = 3.0;
uniform float second_meters = 2.0;
uniform float depth = 1.0;
uniform float bright = 1.0; // 1 where the dust is, 0 for rock.
uniform float drawn = 0.0;

// How high the dust lies, for the stones along the sea, which are buried in it a little.
uniform sampler2D heights : filter_linear, repeat_disable;
uniform vec4 heights_at = vec4(0.0, 0.0, 1.0, 1.0); // Its corner, and how wide and deep it is.
uniform float settles = 0.0; // 1 for what is buried.

// For each row of the drawing: how bright, how large, a number of the floor's own, and how far it has been put out.
// The second line has how warm the dust there is, from all the rows around.
uniform sampler2D levels : filter_nearest, repeat_disable;
uniform vec4 hand = vec4(0.0, 0.0, 4.0, 0.0); // Where the light is that is being put out (x, z), and how far its windows reach.

const float ROW = 0.25; // All of this is also in p84_tower.gd.
const float FOOT = -12.0;
const int ROWS = 105;
const int STREET = 9;

varying vec3 place;
varying vec3 facing;

float half_wide(int row) {
	return row < STREET ? 4.1 : row < 97 ? 2.9 : row < 101 ? 1.9 : 1.05;
}

// A line scratched into the dust: how deep, and which way its sides lean.
vec2 scratch(float off, float wide, float soft) {
	float d = off / (wide + soft);
	float deep = exp(-d * d * 2.0) * wide / (wide + soft);
	return vec2(deep, d * deep * 1.6);
}

// How far the marble stands out: its beds, the seams between them, and joints across them.
float carved(vec3 l) {
	float bed = l.y + 0.10 * l.x + 0.06 * l.z + (p84_cloud(l.xy * 0.23 + l.z * 0.2) - 0.5) * 0.9;
	float layer = floor(bed / 0.78);
	float in_ = fract(bed / 0.78);
	float long = (l.x + l.z * 0.9) / (1.3 + 1.9 * p84_hash(vec2(layer, 3.0))) + p84_hash(vec2(layer, 8.0)) * 7.0 + (p84_cloud(l.xy * 1.3 + l.z) - 0.5) * 0.35;
	float joint = abs(fract(long) - 0.5);
	float high = 0.10 * p84_hash(vec2(layer, floor(long + 0.5)));
	high -= 0.075 * smoothstep(0.10, 0.0, in_) + 0.03 * smoothstep(0.03, 0.0, joint) * step(0.72, p84_hash(vec2(layer + 0.5, floor(long))));
	high += 0.05 * p84_cloud(vec2(bed * 6.0, long * 1.5)) + 0.035 * p84_cloud(l.xy * 5.0 + l.z * 4.0) + 0.018 * p84_cloud(l.xy * 13.0 + l.z * 11.0);
	return high;
}

// The same for Low, where what bends the beds and joints is read once for all four places, and the finest grain only
// from close by. `bends` are the two clouds that carved() reads first.
float carved_plainly(vec3 l, vec2 bends, bool fine) {
	float bed = l.y + 0.10 * l.x + 0.06 * l.z + (bends.x - 0.5) * 0.9;
	float layer = floor(bed / 0.78);
	float in_ = fract(bed / 0.78);
	float long = (l.x + l.z * 0.9) / (1.3 + 1.9 * p84_hash(vec2(layer, 3.0))) + p84_hash(vec2(layer, 8.0)) * 7.0 + (bends.y - 0.5) * 0.35;
	float joint = abs(fract(long) - 0.5);
	float high = 0.10 * p84_hash(vec2(layer, floor(long + 0.5)));
	high -= 0.075 * smoothstep(0.10, 0.0, in_) + 0.03 * smoothstep(0.03, 0.0, joint) * step(0.72, p84_hash(vec2(layer + 0.5, floor(long))));
	return high + 0.05 * p84_cloud(vec2(bed * 6.0, long * 1.5)) + (fine ? 0.035 * p84_cloud(l.xy * 5.0 + l.z * 4.0) : 0.0175) + 0.009;
}

// Small stones in the dust, one in some cells of a net: rg how it leans, b how much of it shows here, a its luck.
vec4 pebble(vec2 at, float size, float share) {
	vec2 cell = floor(at / size);
	vec4 luck = vec4(p84_hash(cell + 3.1), p84_hash(cell + 17.7), p84_hash(cell + 41.3), p84_hash(cell + 63.9));
	float wide = size * mix(0.12, 0.30, luck.z * luck.z);
	vec2 off = at - (cell + 0.32 + 0.36 * luck.xy) * size;
	float turn = luck.x * 6.28;
	off = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * off * vec2(1.0, mix(1.1, 1.7, luck.y));
	vec2 round_ = off / wide;
	round_ += 0.16 * sin(round_.yx * 3.0 + luck.w * 9.0); // None is quite round.
	float d = dot(round_, round_);
	vec2 lean = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * round_;
	return vec4(lean, smoothstep(1.0, 0.8, d), luck.w) * step(luck.w, share);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w = sides_that_count(w);
	vec3 local = place - vec3(0.0, base, 0.0);
	float away = distance(CAMERA_POSITION_WORLD, place);
	vec3 p = place / meters;
	bool low = finale_detail < 0.25;

	// The marble. Its beds slope, and each is a little warmer or grayer than the next.
	vec3 marble = vec3(0.0);
	float grit = 0.0;
	float buried = 0.0;
	float over = 0.0; // How high above the dust.
	if (bright < 1.0) {
		grit = dot(three(rock_color, p, w), vec3(0.333)) * 3.6;
	}
	float second = max(1.0 - smoothstep(0.35, 0.65, COLOR.a + (clamp(grit, 0.0, 1.5) - 0.8) * 0.35), bright);
	if (settles > 0.0 && local.z > -3.0 && local.y < 1.5) {
		// Dust has blown against the foot of the stones and lies in what is hollow there.
		over = local.y - texture(heights, (local.xz - heights_at.xy) / heights_at.zw).r;
		buried = smoothstep(0.17, 0.03, over + (p84_cloud(local.xz * 2.3 + local.y) - 0.5) * 0.20 + (clamp(grit, 0.0, 1.5) - 0.8) * 0.06);
		second = max(second, buried);
	}
	// What shows less than this is left out on Low. The answer is the same for all four pixels that a card shades together.
	float edge_ = low ? fwidth(second) + 0.02 : 1.0;
	if (bright < 1.0 && second - edge_ < 0.98) {
		float wide = dot(three(rock_color, p.zxy * 0.21 + 0.37, w.zxy), vec3(0.333)) * 3.6;
		float bed = local.y + 0.10 * local.x + 0.06 * local.z + (p84_cloud(local.xy * 0.23 + local.z * 0.2) - 0.5) * 0.9;
		float band = p84_cloud(vec2(bed * 1.9, local.x * 0.05)) * 0.6 + p84_cloud(vec2(bed * 7.0, local.x * 0.11 + 4.0)) * 0.4;
		float seam = smoothstep(0.075, 0.0, abs(fract(bed / 1.55) - 0.09)) * 0.45 + smoothstep(0.03, 0.0, abs(fract(bed * 1.7 + 0.3) - 0.5)) * 0.2;
		vec2 across = abs(n.z) > abs(n.x) ? local.xy : local.zy;
		float run = p84_clouds(vec2(across.x * 1.9 + p84_cloud(across * 0.7) * 1.4, across.y * 0.16)); // Where water has run down.
		float vein = smoothstep(0.035, 0.0, abs(p84_clouds(across * 0.9 + local.z * 0.3) - 0.5)) * 0.22;
		marble = tint.rgb * mix(vec3(0.72, 0.70, 0.69), vec3(1.05, 1.0, 0.93), band) * mix(0.72, 1.22, clamp(grit * 0.55 + wide * 0.35, 0.0, 1.3));
		marble *= 1.0 - seam * 0.55 * (1.0 - w.y);
		marble *= mix(1.0, 0.60, smoothstep(0.52, 0.8, run) * (1.0 - w.y) * smoothstep(-0.5, 3.0, local.y));
		marble = mix(marble, marble * vec3(0.55, 0.52, 0.52), vein);
	}

	// Dust, soft and pale, with coarser grain blown together in the hollows. On the rock dry earth and grass grow on it.
	vec3 q = place / second_meters;
	q.xz += over / second_meters * vec2(0.6, 0.8); // Up a side it would be drawn out into streaks.
	vec3 powder = vec3(0.0);
	vec2 grain = vec2(0.0);
	float lies = 0.0;
	if (second + edge_ > 0.04) {
		lies = p84_clouds(local.xz * 0.55);
		vec3 sand = texture(second_color, q.xz).rgb;
		vec3 sand_far = texture(second_color, q.zx * 0.19 + 0.21).rgb;
		powder = mix(vec3(dot(sand, vec3(0.333))), sand, 0.45) * mix(0.8, 1.25, dot(sand_far, vec3(0.333))) * second_tint.rgb * mix(0.86, 1.1, lies);
		powder = mix(powder, powder * vec3(0.52, 0.56, 0.36), (1.0 - bright) * smoothstep(0.42, 0.66, lies) * smoothstep(0.2, 1.4, abs(local.y)) * 0.85);
		if (!low || away < 14.0) {
			grain = texture(second_normal, q.xz).xy * 2.0 - 1.0;
		}
	}
	vec3 color = mix(marble, powder, second);

	vec3 rugged = bright < 1.0 && second - edge_ < 0.98 && (!low || away < meters * 12.0) ? three_bump(rock_normal, p, w) : vec3(0.0);
	vec3 bent = n + mix(rugged * depth, vec3(grain.x, 0.0, grain.y) * 0.4, second);

	vec3 fire = vec3(0.0);
	float shade = 1.0;
	float reach_ = 90.0 * mix(0.3, 1.0, finale_detail); // How far off the beds are still carved.
	if (bright < 0.5 && second < 0.99 && away < reach_) {
		float e = 0.02 + away * 0.0016;
		float here;
		vec3 slopes;
		if (low) {
			vec2 bends = vec2(p84_cloud(local.xy * 0.23 + local.z * 0.2), p84_cloud(local.xy * 1.3 + local.z));
			bool fine = away < 9.0;
			here = carved_plainly(local, bends, fine);
			slopes = vec3(carved_plainly(local + vec3(e, 0, 0), bends, fine), carved_plainly(local + vec3(0, e, 0), bends, fine), carved_plainly(local + vec3(0, 0, e), bends, fine)) - here;
		} else {
			here = carved(local);
			slopes = vec3(carved(local + vec3(e, 0, 0)), carved(local + vec3(0, e, 0)), carved(local + vec3(0, 0, e))) - here;
		}
		slopes = clamp(slopes / e, vec3(-1.6), vec3(1.6));
		slopes -= n * dot(slopes, n);
		bent -= slopes * 0.75 * (1.0 - second) * smoothstep(reach_, reach_ * 0.5, away);
		shade = mix(1.0, smoothstep(-0.05, 0.10, here), 0.55 * (1.0 - second) * smoothstep(reach_, reach_ * 0.8, away));
	}
	float close_ = smoothstep(9.0, 4.0, away) * second * smoothstep(0.6, 0.85, n.y);
	if (close_ > 0.0) {
		// From close by the dust has low ripples, laid by the wind, and small stones lie in it. None where the tower is drawn.
		float bare = drawn > 0.5 ? smoothstep(4.2, 5.2, abs(local.z)) : 1.0;
		float swept = smoothstep(0.40, 0.62, lies) * close_ * bare;
		float phase = local.x * 46.0 + local.z * 17.0 + p84_cloud(local.xz * 1.6) * 16.0;
		bent.xz -= vec2(0.94, 0.35) * (cos(phase) + 0.35 * cos(phase * 2.0 + 0.8)) * 0.13 * swept;
		color *= 1.0 + 0.05 * sin(phase) * swept;
		for (int i = 0; i < 2; i++) {
			vec4 stone = pebble(local.xz + float(i) * 5.3, i == 0 ? 0.31 : 0.085, i == 0 ? 0.22 : 0.45 * smoothstep(0.35, 0.6, 1.0 - lies));
			stone.b *= close_ * bare;
			color = mix(color, tint.rgb * mix(0.45, 0.95, fract(stone.a * 37.0)) * mix(0.8, 1.15, grain.x * 0.5 + 0.5), stone.b * 0.8);
			bent = mix(bent, normalize(vec3(stone.r, 0.85, stone.g)), stone.b);
		}
	}
	// On Low only as far as the drawing and its warm light reach: the street is wider than the rest.
	if (drawn > 0.5 && abs(local.z) < 9.4 && local.x > FOOT - 1.0 && local.x < 17.4 && (!low || abs(local.z) < (local.x < FOOT + 2.6 ? 6.5 : 5.2) || abs(local.x - FOOT - 2.5) < 0.6)) {
		// Drawn by hand, so no line is quite straight, and the dust has blown over some of it.
		vec2 at = local.xz + (vec2(p84_cloud(local.xz * 1.7), p84_cloud(local.zx * 1.7 + 9.0)) - 0.5) * 0.05;
		if (!low || away < 6.0) {
			at += (vec2(p84_cloud(local.xz * 11.0), p84_cloud(local.zx * 11.0)) - 0.5) * 0.016;
		}
		vec2 step_ = max(fwidth(local.xz), vec2(0.0005));
		float soft = max(step_.x, step_.y);
		float up = (at.x - FOOT) / ROW;
		int row = int(floor(up));
		float hw = half_wide(row);
		vec2 lean = vec2(0.0);
		float deep = 0.0;
		float blown = smoothstep(0.62, 0.80, p84_clouds(local.xz * 0.8 + 20.0));
		// The outline, the street, the steps of the crown and the mast.
		vec2 line;
		if (row >= 0 && row < ROWS) {
			line = scratch(abs(at.y) - hw - 0.05, 0.035, step_.y);
			deep = max(deep, line.x); lean.y += line.y * sign(at.y);
			line = scratch((fract(up + 0.5) - 0.5) * ROW, 0.007, step_.x) * step(abs(at.y), hw);
			deep = max(deep, line.x * 0.5); lean.x += line.y * 0.6;
		}
		float ends[5] = float[](0.0, 10.0, 97.0, 101.0, 105.0);
		float wides[5] = float[](4.1, 4.1, 2.9, 1.9, 1.05);
		for (int i = 0; i < 5; i++) {
			if (low && abs(at.x - FOOT - ends[i] * ROW) > 0.3 + soft * 3.0) {
				continue;
			}
			line = scratch(at.x - FOOT - ends[i] * ROW + (i == 1 ? 0.06 : 0.0), i == 1 ? 0.05 : 0.03, step_.x) * step(abs(at.y), i == 1 ? 9.0 - p84_cloud(at.xy * 3.0) : wides[i] + 0.06);
			deep = max(deep, line.x); lean.x += line.y;
		}
		line = scratch(at.y, 0.03, step_.y) * step(FOOT + 105.0 * ROW, at.x) * step(at.x, 16.6);
		deep = max(deep, line.x); lean.y += line.y;

		// The windows.
		if (row >= -1 && row <= ROWS && row != STREET) {
			vec4 of = texelFetch(levels, ivec2(clamp(row, 0, 127), 0), 0);
			float pitch = row < STREET ? 0.82 : 0.29;
			float cell = (at.y + hw) / pitch;
			float column = floor(cell);
			vec2 middle = vec2(FOOT + (float(row) + 0.5) * ROW, (column + 0.5) * pitch - hw);
			vec2 seed = vec2(float(row) * 1.37 + 3.0, column * 2.11 + 5.0);
			float inside = step(0.0, cell) * step(cell, hw * 2.0 / pitch - 0.02) * step(0.0, up) * step(up, float(ROWS));
			float lit = step(0.001, of.r) * step(p84_hash(seed), 0.42 + 0.6 * of.g);
			vec2 size = vec2(row < STREET ? 0.062 : 0.066, row < STREET ? 0.25 : 0.072) * mix(0.85, 1.2, of.g * lit);
			vec2 off = at - middle;
			vec2 box = abs(off) - size + 0.012;
			float far = length(max(box, 0.0)) + min(max(box.x, box.y), 0.0) - 0.012;
			vec2 way = box.x > box.y ? vec2(sign(off.x), 0.0) : vec2(0.0, sign(off.y));
			float clear_ = 1.0 - smoothstep(0.012, 0.07, soft);
			lean += way * (exp(-pow(abs(far / 0.016), 2.0)) * -0.9 + exp(-pow(abs((far - 0.036) / 0.02), 2.0)) * 0.4) * clear_ * inside;
			// Farther off a window is smaller than a dot, and only its share of the light is left.
			vec2 cover = clamp((size - abs(off)) / step_ + 0.5, vec2(0.0), vec2(1.0)) * min(vec2(1.0), 2.0 * size / step_);
			float open_ = cover.x * cover.y * inside;
			deep = max(deep, open_ * mix(0.75, 1.0, lit));
			// Those farthest from the hand go out first.
			float left = 1.0 - distance(middle, hand.xy) / hand.z;
			float alive = of.a > 0.0 ? smoothstep(0.0, 0.10, left - of.a * 1.12 + 0.12) : 1.0;
			float beat = 1.0 + 0.10 * sin(TIME * (0.5 + of.b) + seed.y * 9.0) + 0.06 * sin(TIME * 2.3 + seed.x * 5.0);
			float power = of.r * mix(0.55, 1.15, p84_hash(seed + 40.0)) * beat * lit * alive * embers;
			float coals = 1.0;
			float ash = mix(1.0, 0.45, blown);
			if (!low || (clear_ > 0.02 && inside > 0.0)) {
				coals = mix(1.0, 0.62 + 0.75 * p84_clouds(local.xz * 26.0 + TIME * 0.05), clear_);
				ash *= mix(1.0, 0.75 + 0.25 * smoothstep(0.3, 0.6, p84_cloud(local.xz * 34.0)), clear_);
			}
			vec3 gold = mix(vec3(1.0, 0.36, 0.075), vec3(1.0, 0.60, 0.22), clamp(power * 0.75, 0.0, 1.0));
			fire += gold * power * open_ * coals * ash * mix(3.4, 1.35, clear_) * mix(1.0, 1.0 - 0.35 * smoothstep(0.03, 0.0, -far), clear_); // From close by they are embers in a hollow.
			fire += gold * power * exp(-max(far, 0.0) * 26.0) * (1.0 - open_) * 0.30 * inside * color;
		}
		// The dust between them is lit too.
		float warm = row >= -4 && row <= ROWS + 3 ? texelFetch(levels, ivec2(row + 4, 1), 0).r : 0.0;
		fire += color * vec3(1.0, 0.44, 0.13) * warm * 0.085 * embers * exp(-max(abs(at.y) - hw + 0.3, 0.0) * 1.6);
		deep *= 1.0 - blown * 0.8;
		lean *= 1.0 - blown * 0.8;
		shade *= 1.0 - deep * 0.62;
		bent.xz += lean;
	}
	bent = normalize(bent);
	// In the dust the shade of those who lie there is only faint. What has blown against a stone is as light as the rest.
	float open_air = mix(COLOR.r, 1.0, max(bright * 0.62, buried * 0.55));
	vec2 reach = mix(COLOR.gb, vec2(1.0), max(bright * 0.35, buried * 0.8));
	bent = normalize(mix(bent, vec3(n.x * 0.35, 1.0, n.z * 0.35), buried * 0.85));
	vec3 light = finale_light(place, bent, open_air, reach * vec2(p84_last(local.y), 1.0), 0.12) + p84_warm(place, n) * COLOR.r * (1.0 - drawn * smoothstep(3.4, 2.4, abs(local.z)));
	light += vec3(1.0, 0.86, 0.62) * gloria * 0.10 * COLOR.r;
	// Crystals in the marble catch the light close by.
	float spark = 0.0;
	if (away < 5.0) {
		vec3 view = normalize(CAMERA_POSITION_WORLD - place);
		spark = step(0.985, p84_hash(floor(place.xz * 210.0) + floor(place.y * 210.0))) * smoothstep(5.0, 1.0, away);
		spark *= pow(max(sin(dot(view, vec3(41.0, 67.0, 53.0)) + p84_hash(floor(place.xz * 210.0)) * 40.0), 0.0), 8.0);
	}
	ALBEDO = color * shade;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = mix(0.8, 0.96, second);
	SPECULAR = 0.25;
	AO = open_air;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = color * shade * light * (1.0 + spark * 3.0) + fire;
}
