shader_type spatial;
// The dome of beaten silver: leaf, ribs and rings of gold, painted stars, punched dots as on a panel, and the
// path of Mercury as it is seen from the earth, engraved over all of it. The same is drawn below the water.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "d88_mirror.gdshaderinc"
#include "res://game/finale/finale_detail.gdshaderinc"

uniform sampler2D engraved : repeat_disable, filter_linear_mipmap_anisotropic; // tools/finale/land/d88_dome.py: how far from a line, and how far along it.
uniform float lit = 0.0; // How many of the rings shine, from the lowest.
uniform float traced = 0.0; // How much of Mercury's path shines, up to 1.
uniform vec3 silver : source_color = vec3(0.76, 0.84, 0.95);
uniform vec3 gold : source_color = vec3(1.0, 0.74, 0.31);

varying vec3 place;
varying flat float copy;

const float RINGS[7] = {22.5, 31.0, 40.5, 51.0, 62.0, 72.0, 80.0}; // Degrees up. Also in d88_pond.gd.

void vertex() {
	bool is_copy = d88_is_copy(MODEL_MATRIX);
	copy = is_copy ? 1.0 : 0.0;
	place = d88_upright((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, is_copy);
}

float star(vec2 p, float r, float px) {
	float a = atan(p.x, p.y);
	return smoothstep(px, -px, length(p) - r * mix(0.34, 1.0, pow(abs(cos(a * 4.0)), 6.0)));
}

void fragment() {
	vec3 way = normalize(place - vec3(0.0, water, 0.0));
	vec3 eye = d88_upright(CAMERA_POSITION_WORLD, copy > 0.5);
	vec3 view = normalize(eye - place);
	float up = asin(clamp(way.y, -1.0, 1.0));
	float turn = atan(way.x, -way.z);
	float degrees_ = up * 57.29578;
	float high = up * D88_RADIUS;
	float around_ = cos(up) * D88_RADIUS; // How far a radian reaches at this height.
	float px = (length(dFdx(place)) + length(dFdy(place))) * 0.5 + 0.0005;

	// Leaves in rows. Each row has as many as fit.
	float row = floor(high / 0.45);
	float count = max(floor(TAU * cos((row + 0.5) * 0.45 / D88_RADIUS) * D88_RADIUS / 0.45), 1.0);
	float column = turn / TAU * count;
	vec3 lie = d88_chance(vec2(floor(column), row + 3.0));
	vec2 on = vec2(fract(column), fract(high / 0.45)) * 0.45;
	float lap = d88_line(min(on.x, on.y), 0.008, px);
	// Hammer marks, seen by how they throw the light back.
	float near = smoothstep(0.35, 0.06, px * 3.6 * 0.5) * step(0.25, finale_detail); // Not on Low, which is too coarse for them.
	vec2 dent_at = vec2(0.0);
	if (near > 0.0) {
		vec2 beat = vec2(turn * around_, high) * 3.6;
		dent_at = fract(beat) - 0.5 - (d88_chance(floor(beat) + 17.0).xy - 0.5) * 0.4;
	}
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.001), way) + vec3(1e-12));
	vec3 over = cross(way, side);
	vec3 n = -way + side * ((lie.x - 0.5) * 0.13 + dent_at.x * 0.13 * near) + over * ((lie.y - 0.5) * 0.13 + dent_at.y * 0.13 * near);
	n = normalize(n);

	// Bright above the drum, deep blue in the middle, and bright again round the crown.
	float glaze = smoothstep(24.0, 46.0, degrees_) * smoothstep(86.0, 66.0, degrees_);
	float drift = texture(engraved, way.xz * 0.37 + 0.5).b;
	// Silver is as bright as what it throws back, so every leaf differs, and changes as one walks.
	vec3 back = reflect(-view, n);
	vec3 crown = normalize(vec3(0.0, D88_RADIUS + water, 0.0) - place);
	float toward = max(dot(back, crown), 0.0);
	float gleam = pow(abs(toward), 7.0);
	float sheen = 0.5 + 0.5 * sin(dot(back.xz, vec2(3.1, 4.3)) + back.y * 5.0 + drift * 3.0);
	vec3 leaf = silver * mix(0.95, 1.05, lie.z) * mix(0.88, 1.08, drift) * (0.17 + 0.10 * sheen + 0.40 * pow(abs(toward), 3.0));
	// Each strip between two ribs swells a little, and shines along its middle.
	float middle = abs(fract(turn / TAU * 48.0) - 0.5) * 2.0; // 0 on a rib.
	leaf *= mix(0.62, 1.75, pow(abs(middle), 1.8));
	leaf = mix(leaf, leaf * vec3(0.14, 0.27, 0.95) + vec3(0.010, 0.032, 0.16) * mix(0.75, 1.25, lie.z), glaze * 0.92);
	leaf *= 1.0 - lap * 0.13;
	leaf += silver * pow(abs(gleam), 5.0) * 0.6 * mix(1.0, 0.4, glaze);
	leaf += vec3(1.0, 0.86, 0.62) * 0.34 * smoothstep(23.5, 17.0, degrees_) * mix(0.9, 1.1, lie.x);
	vec3 color = leaf;

	// Between the ribs, small stars, more of them where the blue is deep.
	float srow = floor(high / 1.05);
	float sn = max(floor(TAU * cos((srow + 0.5) * 1.05 / D88_RADIUS) * D88_RADIUS / 1.05), 1.0);
	float sc = turn / TAU * sn + srow * 0.5;
	vec3 own = d88_chance(vec2(floor(sc) + 40.0, srow));
	vec2 q = vec2(fract(sc) - 0.5, fract(high / 1.05) - 0.5) * 1.05 - (own.xy - 0.5) * 0.45;
	float size = mix(0.035, 0.15, own.z * own.z);
	float shine = 0.75 + 0.25 * sin(TIME * (0.4 + own.x) + own.y * 60.0);
	color = mix(color, gold * mix(0.55, 1.25, glaze) * shine, star(q, size, px) * step(degrees_, 78.0));

	// Mercury's path.
	vec2 flat_ = vec2(sin(turn), -cos(turn)) * (1.0 - up / (0.5 * PI));
	vec4 line = texture(engraved, flat_ * 0.5 + 0.5);
	float metres = (line.r - 0.5) * 2.4; // Down to less than nothing inside the line.
	float path = smoothstep(px, -px, metres - 0.035) * clamp(0.07 / px, 0.0, 1.0);
	float groove = smoothstep(px + 0.03, 0.0, abs(metres - 0.08)) * clamp(0.05 / px, 0.0, 1.0);
	float shows = smoothstep(line.g - 0.01, line.g + 0.01, traced * 1.03 - 0.015);
	color *= 1.0 - groove * 0.45;
	color = mix(color, gold * mix(0.55, 2.0, shows), path);
	color += gold * exp(-max(metres, 0.0) * 5.0) * 0.32 * shows;

	// Rays that rise from the drum all the way round, straight and waved by turns.
	float climb = (degrees_ - 17.6) * D88_RADIUS / 57.29578;
	float many_rays = 192.0;
	float which = floor(turn / TAU * many_rays);
	bool waved = mod(which, 2.0) > 0.5;
	float tall = waved ? 2.3 : mod(which, 4.0) < 0.5 ? 3.4 : 1.5;
	float ray_x = (fract(turn / TAU * many_rays) - 0.5) / many_rays * TAU * around_ - (waved ? 0.07 * sin(climb * 5.0) * clamp(climb, 0.0, 1.0) : 0.0);
	float ray_w = (waved ? 0.085 : 0.15) * clamp(1.0 - climb / tall, 0.0, 1.0);
	float ray_on = d88_line(ray_x, ray_w, px) * step(0.0, climb) * step(climb, tall);
	color *= 1.0 - d88_line(ray_x, ray_w + 0.03, px) * step(climb, tall) * 0.35;
	color = mix(color, gold * (0.62 + 0.38 * sign(ray_x) * (waved ? 0.0 : 1.0) + 0.5 * gleam) * mix(1.0, 1.7, smoothstep(0.0, 2.0, lit)), ray_on);

	// Ribs: sixteen strong ones that stand on the posts of the frieze, and thin ones between them.
	float rib = (fract((turn / TAU) * 16.0) - 0.5) / 16.0 * TAU * around_;
	float thin = (fract((turn / TAU) * 48.0) - 0.5) / 48.0 * TAU * around_;
	float open = smoothstep(84.0, 78.0, degrees_);
	float shade = d88_line(rib, 0.17, px) * open;
	color *= 1.0 - shade * 0.6;
	float round_ = clamp(1.0 - abs(rib) / 0.11, 0.0, 1.0);
	color = mix(color, gold * (0.35 + 0.65 * round_) * (0.75 + 0.5 * gleam), d88_line(rib, 0.105, px) * open);
	color = mix(color, gold * 0.62, d88_line(thin, 0.018, px) * open);
	// Punched dots on both sides of the strong ribs.
	vec2 punch = vec2(abs(rib) - 0.27, (fract(high / 0.16) - 0.5) * 0.16);
	color = mix(color, gold * 0.9, smoothstep(px, -px, length(punch) - 0.034) * clamp(0.05 / px, 0.0, 1.0) * open);
	color *= 1.0 - d88_line(length(punch) - 0.045, 0.012, px) * 0.4 * open;

	// Rings, each with a row of small arches or stars below it. They light one after another.
	for (int i = 0; i < 7; i++) {
		float d = (degrees_ - RINGS[i]) * D88_RADIUS / 57.29578;
		if (abs(d) > 1.6) {
			continue;
		}
		float on_ = smoothstep(float(i), float(i) + 1.0, lit);
		float flash = on_ * (1.0 - smoothstep(float(i) + 1.0, float(i) + 3.5, lit));
		float many = floor(TAU * around_ / 0.5 / 16.0) * 16.0;
		float u = (fract(turn / TAU * many) - 0.5) / many * TAU * around_;
		float ring = max(d88_line(d, 0.075, px), max(d88_line(d - 0.2, 0.018, px), d88_line(d + 0.2, 0.018, px)));
		float arch = d88_line(length(vec2(u, max(-(d + 0.42), 0.0) * 0.0 + (d + 0.62) * step(d, -0.4))) - 0.2, 0.012, px) * step(d, -0.4) * step(-0.95, d);
		arch = max(arch, star(vec2(u, d + 0.62), 0.11, px));
		arch = max(arch, smoothstep(px, -px, length(vec2(abs(u) - 0.25, d + 0.36)) - 0.03));
		color *= 1.0 - (d88_line(d, 0.13, px)) * 0.5;
		vec3 shine_ = gold * mix(0.6, 1.9, on_) + vec3(1.0, 0.9, 0.7) * flash * 1.6;
		color = mix(color, shine_, max(ring, arch * mix(0.7, 1.0, on_)));
		color += gold * exp(-abs(d) * 2.6) * (0.20 * on_ + 0.5 * flash);
	}

	// The crown: rays round a disc of light, with thin circles in it.
	float far = (90.0 - degrees_) * D88_RADIUS / 57.29578;
	if (far < 6.0) {
		float rays = fract(turn / TAU * 48.0) - 0.5;
		float alternate = mod(floor(turn / TAU * 48.0), 2.0);
		float ends = mix(4.0, 3.1, alternate);
		float ray = d88_line(rays / 48.0 * TAU * far, 0.14 * clamp((ends - far) / 2.2, 0.0, 1.0), px) * step(1.7, far) * step(far, ends);
		color = mix(color, gold * 1.35, ray);
		float disc = smoothstep(px, -px, far - 1.75);
		vec3 white = vec3(1.0, 0.95, 0.83) * mix(1.5, 2.4, smoothstep(1.75, 0.2, far));
		color = mix(color, white, disc);
		for (int i = 0; i < 4; i++) {
			color = mix(color, gold * 0.95, d88_line(far - 0.45 - 0.45 * float(i), 0.03, px));
		}
		color += vec3(1.0, 0.92, 0.75) * exp(-far * 0.75) * 0.65;
	}
	ALBEDO = color;
}
