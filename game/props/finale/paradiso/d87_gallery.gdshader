shader_type spatial;
// The ring round the opening: nacre inlaid with lapis, silver and gold, with the phases of the
// moon in a row of medallions. Its vault below is painted with stars.
render_mode unshaded;
#include "d87_pearl.gdshaderinc"

const float COUNT = 36.0;

varying vec3 p;
varying vec3 at;
varying vec3 facing;

void vertex() {
	p = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
}

float edge(float x, float wide) { // A line at 0.
	float soft = fwidth(x) + 0.0015;
	return smoothstep(wide + soft, wide - soft * 0.3, abs(x)) * clamp(wide * 2.0 / soft, 0.0, 1.0);
}

float within(float x) {
	float soft = fwidth(x) + 0.001;
	return smoothstep(soft, -soft, x);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec2 q = p.xz - vec2(0.0, 21.5);
	float r = length(q);
	float a = atan(q.x, q.y) / 6.2832 + 0.5;
	float gold = 0.0;
	float silver = 0.0;
	float blue = 0.0;
	float open = COLOR.r;
	float reach = 1.0;
	vec3 lines = vec3(0.0, 0.0, 0.5);
	float cloud = pearl_cloud(p * 2.3);
	if (n.y > 0.6 && p.y > 25.98) {
		// Planks of shell, cut along the rings.
		float ring_ = r < 12.55 ? 0.0 : r < 15.95 ? 1.0 : 2.0 + floor((r - 15.95) / 0.62);
		float planks = ring_ < 1.5 ? 72.0 : 96.0;
		float turn = a * planks + ring_ * 0.5;
		lines = vec3(0.0, 0.0, pearl_chance(vec3(floor(turn), ring_, 4.0)));
		float seam = edge((fract(turn + 0.5) - 0.5) * 6.2832 * r / planks, 0.004) + (ring_ > 1.5 ? edge((fract((r - 15.95) / 0.62 + 0.5) - 0.5) * 0.62, 0.004) : 0.0);
		lines.y = seam * 1.6;
		lines.x = pearl_line(p.x * 0.7 + p.z * 0.5 + cloud * 0.4 + lines.z * 3.0, 0.07, 0.004) * 0.6;
		gold = within(r - 11.44) + edge(r - 11.62, 0.012) + edge(r - 12.48, 0.012) + edge(r - 12.56, 0.028) + edge(r - 15.95, 0.028) + edge(r - 16.05, 0.01);
		// A band of lapis with stars.
		float band = within(abs(r - 12.05) - 0.4);
		float stars = 90.0;
		vec2 c = vec2((fract(a * stars) - 0.5) * 6.2832 * r / stars, r - 12.05);
		blue = band;
		gold += pearl_star(c / 0.2, 8.0) * band;
		// The medallions.
		float cell = floor(a * COUNT);
		vec2 m = vec2((fract(a * COUNT) - 0.5) * 6.2832 * 14.25 / COUNT, r - 14.25);
		float far = length(m);
		float disk = within(far - 0.98);
		gold = gold * (1.0 - disk) + edge(far - 1.02, 0.03) + edge(far - 1.12, 0.008) + edge(far - 0.8, 0.01);
		blue = max(blue, disk);
		float share = (cell + 0.5) / COUNT;
		float lit = cos(share * 6.2832);
		float side = share < 0.5 ? 1.0 : -1.0;
		float moon = within(far - 0.62);
		float half_ = sqrt(max(0.3844 - m.y * m.y, 0.0));
		float shown = within(lit * half_ - m.x * side);
		silver = moon * shown;
		gold += edge(far - 0.63, 0.008);
		float t = atan(m.x, m.y) / 6.2832 * 24.0;
		gold += within(length(vec2((fract(t) - 0.5) * 0.236, far - 0.9)) - 0.022) * disk;
		// Small circles in the corners between them.
		vec2 k = vec2((fract(a * COUNT + 0.5) - 0.5) * 6.2832 * r / COUNT, abs(r - 14.25) - 1.12);
		float knot = length(k);
		gold += edge(knot - 0.3, 0.014) + within(knot - 0.06) + edge(knot - 0.2, 0.006);
		blue = max(blue, within(knot - 0.3) * (1.0 - within(knot - 0.2)));
		reach = 1.0;
	} else if (p.y > 24.99 && r < 11.5) {
		// The lip, and the moldings of its inner face.
		float leaf = 1.0 - within(abs(p.y - 25.57) - 0.17);
		gold = leaf;
		blue = 1.0;
		float stars = 120.0;
		gold += pearl_star(vec2((fract(a * stars) - 0.5) * 6.2832 * 11.05 / stars, p.y - 25.57) / 0.15, 6.0);
		reach = p.y > 25.9 ? 1.0 : 0.55;
		open = 0.9;
	} else {
		// The vault below, a painted heaven.
		reach = 0.16;
		blue = 1.0;
		open = 0.75;
		float ribs = 36.0;
		gold = edge((fract(a * ribs) - 0.5) * 6.2832 * r / ribs, 0.022) + edge(r - 11.6, 0.03) + edge(r - 11.75, 0.01) + edge(r - 13.6, 0.022) + edge(r - 15.7, 0.022) + edge(r - 17.6, 0.03);
		float ring_ = r < 13.6 ? 0.0 : r < 15.7 ? 1.0 : 2.0;
		float middle = ring_ < 0.5 ? 12.65 : ring_ < 1.5 ? 14.65 : 16.6;
		vec2 c = vec2((fract(a * ribs + 0.5) - 0.5) * 6.2832 * r / ribs, r - middle);
		gold += pearl_star(c / (0.4 + ring_ * 0.08), 8.0) + edge(length(c) - 0.72, 0.012);
	}
	gold = clamp(gold, 0.0, 1.0);
	vec3 color = vec3(0.0);
	if (blue < 0.999) {
		color = pearl(p, at, normalize(n + vec3(cloud - 0.5, 0.0, 0.5 - cloud) * 0.05), n, view, open, reach, lines, 0.6);
	}
	float veins = 0.0;
	if (blue > 0.001 && finale_detail > 0.25) {
		veins = smoothstep(0.03, 0.0, abs(pearl_cloud(p * 1.7 + cloud) - 0.5));
	}
	vec3 stone = PEARL_LAPIS * mix(0.6, 1.8, cloud) + vec3(0.1, 0.13, 0.2) * veins * 0.35;
	float polish = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 4.0);
	color = mix(color, stone * (finale_light(at, n, open, vec2(reach, 0.0), 0.5) * 1.1 + 0.12) + finale_sky.rgb * polish * 0.6 * reach, blue);
	if (silver > 0.001) {
		float dent = pearl_cloud(p * 6.0);
		vec3 leaf_ = vec3(0.86, 0.88, 0.93) * (finale_light(at, n, open, vec2(reach, 0.0), 0.4) * (0.75 + 0.3 * dent) + finale_sky.rgb * 0.35);
		color = mix(color, leaf_, silver);
	}
	color = mix(color, pearl_gilt(p, at, n, view, reach, 0.09) + PEARL_GOLD * 0.05, gold);
	ALBEDO = color;
}
