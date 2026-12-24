shader_type spatial;
// The white whale in the dark. He is bent just as chase_whale.gdshader bends him (keep the two
// alike), but lit by the sea of level 53, where he is a paleness before he is a shape.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "deep_water.gdshaderinc"

uniform sampler2D skin : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float beat = 0.0;
uniform float beat_size = 0.6;
uniform float arch = 0.0;
uniform float bend = 0.0;
uniform float jaw = 0.0;
uniform float breath = 0.0; // How full he is, 0 to 1
uniform float lid = 1.0; // 1 is shut
uniform vec2 gaze = vec2(0.0); // Where the eye looks, across it and up it
uniform float seen = 1.0;

varying vec4 part;
varying vec3 world;
varying vec3 way_up;
varying vec3 way_along;
varying vec3 lit;
varying float day;

const float NECK = -2.6;
const vec3 HINGE = vec3(0.0, -1.75, -3.35);

void curl(inout vec2 q, inout vec2 n, float k) {
	if (abs(k) < 0.0001) {
		return;
	}
	float a = k * q.y;
	float c = cos(a), s = sin(a);
	float r = 1.0 / k;
	q = vec2((q.x + r) * c - r, (q.x + r) * s);
	n = vec2(n.x * c - n.y * s, n.x * s + n.y * c);
}

void vertex() {
	part = COLOR;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	vec3 t = TANGENT;
	float chest = (p.z - 1.5) / 4.5;
	p.xy *= 1.0 + 0.022 * breath * exp(-chest * chest);
	float open = jaw * part.r;
	if (open != 0.0) {
		float c = cos(open), s = sin(open);
		vec3 q = p - HINGE;
		p = HINGE + vec3(q.x, q.y * c + q.z * s, -q.y * s + q.z * c);
		n = vec3(n.x, n.y * c + n.z * s, -n.y * s + n.z * c);
	}
	p.y += part.g * part.g * 0.28 * sin(beat * 0.5) * sign(beat_size);
	float d = max(p.z - NECK, 0.0) / 16.6;
	float swing = beat - d * 1.9;
	float rise = beat_size * d * d * sin(swing);
	float slope = beat_size * (2.0 * d * sin(swing) - 1.9 * d * d * cos(swing)) / 16.6;
	float f = smoothstep(19.6, 21.4, p.z + 10.0) * 0.55 * beat_size * cos(swing + 0.5);
	p.y += (p.z - 11.0) * f * 0.35;
	slope += f * 0.35;
	p.y += rise;
	p.z -= slope * p.y * 0.8;
	n = normalize(vec3(n.x, n.y + slope * n.z, n.z - slope * n.y));
	vec2 q = p.yz, m = n.yz;
	curl(q, m, arch);
	p.yz = q;
	n.yz = m;
	q = p.xz;
	m = n.xz;
	curl(q, m, bend);
	p.xz = q;
	n.xz = m;
	VERTEX = p;
	world = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	way_up = normalize(mat3(MODEL_MATRIX) * n);
	way_along = normalize(mat3(MODEL_MATRIX) * (t - n * dot(n, t)));
	vec3 lean;
	lit = lit_by(world, way_up, lean);
	day = day_at(world) * (0.3 + 0.7 * max(way_up.y, 0.0));
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 to = world - eye;
	float far = length(to);
	vec3 way = to / max(far, 0.001);
	vec3 normal = normalize(way_up);
	float stuff = part.b;
	float fold = part.a;
	vec3 base;
	vec3 own = vec3(0.0);
	if (stuff < 0.1) {
		vec3 near = texture(skin, UV).xyz;
		vec3 fine = texture(skin, UV * vec2(7.0, 9.0) + 0.37).xyz;
		vec2 slope = (near.xy - 0.5) * 2.0 + (fine.xy - 0.5) * 0.2;
		normal = normalize(normal + way_along * slope.x * 0.6 - cross(normal, way_along) * slope.y * 0.6);
		float s = clamp(near.z * (0.82 + 0.22 * fine.z), 0.0, 1.0) * fold;
		base = mix(vec3(0.18, 0.22, 0.225), vec3(0.79, 0.76, 0.66), smoothstep(0.18, 0.86, s));
	} else if (stuff < 0.3) {
		base = mix(vec3(0.05), vec3(0.47, 0.45, 0.45), fold);
	} else if (stuff < 0.5) {
		base = vec3(0.72, 0.60, 0.40);
	} else if (stuff < 0.7) {
		base = vec3(0.016, 0.006, 0.003);
	} else if (stuff < 0.9) {
		base = vec3(0.035, 0.025, 0.013) * fold;
	} else { // His eye. It opens, and it follows.
		vec2 e = UV;
		vec2 at = e - gaze * 0.34;
		float r = length(at);
		float pupil = smoothstep(0.03, -0.03, length(at * vec2(0.62, 1.25)) - 0.22);
		vec3 iris = mix(vec3(0.10, 0.055, 0.02), vec3(0.012, 0.01, 0.01), smoothstep(0.2, 0.62, r));
		iris += vec3(0.05, 0.03, 0.01) * smoothstep(0.1, 0.0, abs(r - 0.42));
		base = mix(iris, vec3(0.0004), pupil) * 2.2;
		vec2 spark = e - vec2(-0.18, 0.26);
		own = vec3(0.10, 0.15, 0.15) * smoothstep(0.13, 0.03, length(spark)) + vec3(0.02, 0.035, 0.035) * smoothstep(0.1, 0.02, length(e - vec2(0.2, -0.2)));
		float shut = smoothstep(-0.03, 0.03, abs(e.y) - (1.0 - lid) * 0.9 + 0.12 * e.x * e.x);
		base = mix(base, vec3(0.22, 0.23, 0.22) * (0.6 + 0.4 * abs(e.y)), shut);
		own *= 1.0 - shut;
	}
	if (!FRONT_FACING) {
		normal = -normal;
	}
	float up = normal.y * 0.5 + 0.5;
	// White gathers what light there is: he shows from farther off than anything else here.
	vec3 pale = vec3(0.050, 0.062, 0.062) * (0.22 + 0.95 * up * up);
	vec3 light = lit + pale + DAY * day * (0.4 + 1.2 * caustic(world.xz + world.y * 0.3));
	light += vec3(0.02, 0.2, 0.23) * ringing(world) * 0.3;
	light *= fold * mix(0.55, 1.0, up);
	vec3 color = (base * light + own * (0.3 + 4.0 * lit)) * exp(-LOST * vec3(0.8, 0.62, 0.62) * far) + air(eye, way, far);
	// Where the room ends, he does not. The dark has the rest of him.
	vec3 room = vec3(min(19.83 - abs(world.x), 14.83 - world.z), bed + 5.6 - world.y, 1.0);
	float there = smoothstep(0.05, 2.6, room.x) * smoothstep(0.02, 0.7, room.y) * seen;
	ALBEDO = dither(mix(air(eye, way, 60.0), color, there), FRAGCOORD.xy);
}
