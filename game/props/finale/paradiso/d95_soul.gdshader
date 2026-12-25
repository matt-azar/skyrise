shader_type spatial;
// One of the blessed in the rose: a picture of a sculpted figure (tools/finale/d95_sprites.py) that
// keeps its relief, lit from the heart. They sit on the petals and move with them.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "d95.gdshaderinc"

uniform sampler2D pictures : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 heads[8];

varying vec3 at;
varying vec2 cell;
varying flat vec3 side;
varying flat vec4 mine;
varying flat float lit;
varying flat float where_;
varying flat int kind;

void vertex() {
	// INSTANCE_CUSTOM: place on the spiral, turn of the petal, u, v. COLOR: kind / 8, seed, size / 8.
	vec4 where = INSTANCE_CUSTOM;
	mine = COLOR;
	where_ = where.x;
	kind = int(COLOR.r * 8.0 + 0.5);
	at = petal_at(where.x, where.y, where.z, where.w);
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	vec3 way = eye - at;
	side = normalize(vec3(way.z, 0.0, -way.x));
	lit = petal_light(where.x);
	float size = COLOR.b * 8.0 * smoothstep(0.02, 0.4, lit) * smoothstep(0.55, 0.95, clamp(opened * 2.3 - 1.3 * where.x / TURNS, 0.0, 1.0));
	vec3 up = normalize(vec3(0.0, 1.0, 0.0) + normalize(vec3(way.x, 0.0, way.z)) * 0.12);
	at += (side * VERTEX.x + up * (VERTEX.y + 0.40)) * size;
	at += normalize(MIDDLE + vec3(0.0, 30.0, 0.0) - at) * (0.3 + 0.25 * size);
	VERTEX = at;
	cell = mix(UV, vec2(1.0 - UV.x, UV.y), step(0.5, fract(mine.g * 7.0)));
	UV = (vec2(float(kind % 4), float(kind / 4)) + cell) / vec2(4.0, 2.0);
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	if (is_through(at, eye)) {
		discard;
	}
	vec4 seen = texture(pictures, UV);
	vec2 head = heads[kind];
	float round_ = length(cell - head);
	float soft = fwidth(round_) + 0.002;
	float halo = smoothstep(0.098 + soft, 0.098 - soft, round_);
	if (max(seen.a, halo) < 0.42) {
		discard;
	}
	float flip = fract(mine.g * 7.0) >= 0.5 ? -1.0 : 1.0;
	float open_ = min(seen.b * 2.0, 1.0);
	vec3 n = vec3((seen.rg * 2.0 - 1.0) * vec2(flip, 1.0), 0.0);
	n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.0));
	vec3 way = HEART - at;
	vec3 out_ = cross(side, vec3(0.0, 1.0, 0.0));
	vec3 light = normalize(vec3(dot(way, side), way.y, dot(way, out_) * sign(dot(out_, eye - at))));
	float turned = dot(n, light) * 0.5 + 0.5;
	// Linen: lapis only deep in its folds, warm white where the light falls.
	float l = turned * turned * mix(0.35, 1.0, open_) * mix(0.86, 1.08, mine.g) * mix(0.9, 1.1, beams(at));
	vec3 color = mix(vec3(0.16, 0.19, 0.42), vec3(0.88, 0.72, 0.56), smoothstep(0.06, 0.42, l));
	color = mix(color, vec3(1.55, 1.42, 1.18), smoothstep(0.32, 0.92, l));
	float hue = fract(mine.g * 13.0); // A few keep a breath of gold, rose or blue.
	color *= hue < 0.76 ? vec3(1.0) : hue < 0.86 ? vec3(1.02, 0.9, 0.7) : hue < 0.94 ? vec3(1.02, 0.86, 0.82) : vec3(0.84, 0.92, 1.08);
	float far = distance(eye, at);
	float shine = smoothstep(0.02 + soft, 0.0, abs(round_ - 0.088));
	vec3 gold = vec3(1.25, 0.82, 0.32) + vec3(1.5, 1.1, 0.5) * shine;
	color = mix(gold, color, smoothstep(0.3, 0.7, seen.a));
	color = mix(color, BEYOND, dissolved(where_, far));
	ALBEDO = mix(LAPIS * 0.1, color * mix(vec3(0.5, 0.2, 0.06), vec3(1.0), smoothstep(0.25, 0.9, lit)), lit * lit);
}
