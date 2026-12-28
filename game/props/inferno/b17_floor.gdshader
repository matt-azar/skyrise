shader_type spatial;
// The floor of B17. Black marble that mirrors the ceiling, which is whole there, and dark carpet where desks stand.
#include "b17_plan.gdshaderinc"

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 at;

const vec2 GREAT_WEST = vec2(3.6667, 3.4625);

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, BASE, 0.0);
}

float ring(vec2 p, vec4 r) { // How far outside a rectangle.
	vec2 d = max(r.xy - p, p - r.zw);
	return max(d.x, d.y);
}

float line(float d, float half_) {
	float w = max(fwidth(d), 0.002);
	return (1.0 - smoothstep(half_ - w, half_ + w, abs(d))) * min(1.0, half_ / w);
}

float gate(float v) { // On a way through the rings.
	return min(abs(v - 10.95), min(abs(v - 15.0), abs(v - 19.05)));
}

// What a ray that leaves the floor meets before it is at the ceiling: 0 nothing, 1 wood, 2 glass.
float screen(float up, float along, float a, float b) {
	if (along < a || along > b || up > 2.66 || up < 0.0) {
		return 0.0;
	}
	return up > 1.06 && up < 2.42 ? 2.0 : 1.0;
}

vec3 mirrored(vec2 p, vec3 way) {
	vec3 color = vec3(0.0);
	float meet = 0.0;
	float near_ = 1e4;
	vec2 where_ = p;
	for (int i = 0; i < 4; i++) { // Partitions along z.
		float x = i == 0 ? -13.9 : i == 1 ? -10.1 : i == 2 ? 10.1 : 13.9;
		float t = (x - p.x) / (abs(way.x) < 1e-4 ? 1e-4 : way.x);
		float z = p.y + way.z * t;
		if (t > 0.02 && t < near_ && gate(z) > 0.9) {
			float hit = screen(way.y * t, z, 4.7, 25.2);
			if (hit > 0.5) {
				meet = hit;
				near_ = t;
				where_ = vec2(x, z);
			}
		}
	}
	float tz = (25.2 - p.y) / (abs(way.z) < 1e-4 ? 1e-4 : way.z);
	float sx = p.x + way.x * tz;
	if (tz > 0.02 && tz < near_ && abs(abs(sx) - 5.5) > 0.9) {
		float hit = screen(way.y * tz, sx, -10.1, 10.1);
		if (hit > 0.5) {
			meet = hit;
			near_ = tz;
			where_ = vec2(sx, 25.2);
		}
	}
	if (meet > 0.5) {
		float lamp = textureLod(peel_map, plan_uv(where_), 1.0).b;
		return meet > 1.5 ? vec3(0.50, 0.50, 0.38) * (0.05 + lamp * lamp * 0.9) : vec3(0.02, 0.018, 0.014);
	}
	float t = SOFFIT / max(way.y, 0.02);
	vec2 q = p + way.xz * t;
	vec2 out_ = max(abs(q - vec2(0.0, 12.0)) - vec2(17.7, 17.0), 0.0);
	float wall = smoothstep(0.0, 0.3, max(out_.x, out_.y));
	q = clamp(q, vec2(-17.7, -5.0), vec2(17.7, 28.8));
	float shaft = smoothstep(0.1, -0.1, ring(q, vec4(-7.0, 8.0, 7.0, 22.0)));
	float wash = textureLod(peel_map, plan_uv(q), 1.0).g;
	wash = wash * wash * 2.4;
	// Great squares of beams, a cross in each. Never any lead.
	vec2 size = abs(q.x) > 7.0 ? GREAT_WEST : vec2(3.5, 3.45);
	vec2 u = vec2(abs(q.x) > 7.0 ? abs(q.x) - 7.0 : q.x + 7.0, abs(q.x) > 7.0 ? q.y - 1.3 : (q.y < 15.0 ? q.y - 1.3 : q.y - 22.0));
	vec2 c = fract(u / size) * size;
	vec2 e = min(c, size - c);
	float edge = min(e.x, e.y);
	vec2 m = abs(c - size * 0.5);
	float cross_ = min(m.x, m.y);
	float blur = 0.03 + t * 0.006;
	float beam = 1.0 - smoothstep(0.22 - blur, 0.22 + blur, edge);
	float lip = 1.0 - smoothstep(0.0, 0.05 + blur, abs(edge - 0.30));
	float small = 1.0 - smoothstep(0.11 - blur, 0.11 + blur, cross_);
	float bright = mix(0.50, 0.95, max(beam, small * 0.8)) + lip * 0.35;
	color = GOLD * COVE * wash * bright * 0.55;
	return mix(mix(color, vec3(0.05, 0.042, 0.028) + GOLD * 0.10 * wash, wall), vec3(0.012, 0.011, 0.011), shaft);
}

void fragment() {
	vec2 p = at.xz;
	vec3 marble = texture(stone, p * 0.42).rgb;
	float shaft = ring(p, vec4(-7.0, 8.0, 7.0, 22.0));
	float one = ring(p, vec4(-10.1, 4.9, 10.1, 25.2));
	float ax = abs(p.x);
	// Carpet: between the rings, along the outer desks, and none on the ways through.
	float gap_z = gate(p.y) - 1.0;
	float gap_x = abs(ax - 5.5) - 1.0;
	float belt = max(max(10.3 - ax, ax - 13.7), max(5.0 - p.y, p.y - 25.0));
	belt = min(belt, max(max(14.1 - ax, ax - 15.7), max(4.7 - p.y, p.y - 25.0)));
	belt = max(belt, -gap_z);
	belt = min(belt, max(max(25.4 - p.y, p.y - 27.0), max(ax - 9.9, -gap_x)));
	belt = min(belt, max(max(p.y - 4.7, 3.1 - p.y), max(3.5 - ax, ax - 9.9)));
	float board = max(max(9.0 - p.x, p.x - 17.0), max(-4.0 - p.y, p.y - 0.4));
	belt = min(belt, board);
	float soft = max(fwidth(belt), 0.004);
	float cloth = smoothstep(soft, -soft, belt);
	// Bands of paler stone and brass, ring outside ring.
	float band = smoothstep(0.02, -0.02, abs(shaft - 0.55) - 0.16) + smoothstep(0.02, -0.02, abs(shaft - 2.55) - 0.10);
	float pale = clamp(band, 0.0, 1.0) * (1.0 - cloth);
	vec2 slab = abs(fract(p / 1.2) - 0.5) * 1.2;
	float seam = line(0.6 - max(slab.x, slab.y), 0.0025);
	float brass = max(max(line(shaft - 0.36, 0.012), line(shaft - 0.74, 0.012)), max(line(shaft - 2.42, 0.010), line(shaft - 2.68, 0.010)));
	brass = max(brass * (1.0 - cloth), line(belt + 0.0, 0.014));
	marble = mix(marble * 0.75, vec3(0.20, 0.20, 0.19) * (0.6 + 1.6 * marble.g), pale) * (1.0 - 0.6 * seam);
	// The carpet: squares in squares.
	vec2 k = abs(fract(p / 0.62) - 0.5) * 0.62;
	float square = max(k.x, k.y);
	float near_ = 1.0 - smoothstep(0.02, 0.09, fwidth(p.x) + fwidth(p.y));
	float weave = smoothstep(0.35, 0.65, abs(fract(square / 0.103) - 0.5) * 2.0);
	vec3 rug = mix(vec3(0.032, 0.038, 0.034), vec3(0.080, 0.078, 0.058), mix(0.45, weave, near_)) * (0.75 + 0.5 * grain2(p * 90.0) * near_ + 0.2 * grain2(p * 1.4));
	vec3 paint = mix(mix(marble, rug, cloth), vec3(0.62, 0.52, 0.30), brass);
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	way.y = max(-way.y, 0.02);
	vec2 wave = vec2(grain2(p * 3.0), grain2(p * 3.0 + 50.0)) - 0.5;
	way = normalize(way + vec3(wave.x, 0.0, wave.y) * 0.02);
	float slant = 1.0 - way.y;
	float mirror = (0.17 + 0.62 * slant * slant * slant) * (1.0 - cloth) * (1.0 - 0.5 * seam);
	float low = textureLod(peel_map, plan_uv(p), 0.0).b;
	ALBEDO = paint;
	ROUGHNESS = mix(0.30, 0.95, cloth);
	METALLIC = brass * 0.4;
	SPECULAR = mix(0.4, 0.15, cloth);
	EMISSION = mirrored(p, way) * mirror + paint * COVE * low * low * 0.25;
}
