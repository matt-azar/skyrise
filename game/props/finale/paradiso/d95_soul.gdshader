shader_type spatial;
// One of the blessed in the rose: a picture of a sculpted figure (tools/finale/d95_sprites.py) that
// keeps its relief, lit from the heart. They sit on the petals and move with them.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "d95.gdshaderinc"

uniform sampler2D pictures : filter_linear_mipmap, repeat_disable;
uniform vec2 heads[8];

varying vec3 at;
varying flat vec3 side;
varying flat vec4 mine;
varying flat float lit;
varying flat int kind;

void vertex() {
	// INSTANCE_CUSTOM: whorl, turn of the petal, u, v. COLOR: kind / 8, seed, size / 8, many / 64.
	vec4 where = INSTANCE_CUSTOM;
	mine = COLOR;
	kind = int(COLOR.r * 8.0 + 0.5);
	at = petal_at(where.x, where.y, COLOR.a * 64.0, where.z, where.w);
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	vec3 way = eye - at;
	side = normalize(vec3(way.z, 0.0, -way.x));
	float size = COLOR.b * 8.0 * smoothstep(-0.02, 0.3, petal_light(where.x, where.y) - 0.02); // Gone with the light.
	vec3 up = normalize(vec3(0.0, 1.0, 0.0) + normalize(vec3(way.x, 0.0, way.z)) * 0.12);
	float breath = 1.0 + 0.012 * sin(TIME * 0.9 + mine.g * 40.0);
	at += (side * VERTEX.x + up * (VERTEX.y + 0.42) * breath) * size;
	at += normalize(MIDDLE + vec3(0.0, 30.0, 0.0) - at) * 0.5;
	lit = petal_light(where.x, where.y);
	VERTEX = at;
	UV = (vec2(float(kind % 4), float(kind / 4)) + mix(UV, vec2(1.0 - UV.x, UV.y), step(0.5, fract(mine.g * 7.0)))) / vec2(4.0, 2.0);
}

void fragment() {
	vec4 seen = texture(pictures, UV);
	vec2 cell = fract(UV * vec2(4.0, 2.0));
	vec2 head = heads[kind];
	if (fract(mine.g * 7.0) >= 0.5) {
		head.x = 1.0 - head.x;
	}
	float round_ = length(cell - head);
	float halo = smoothstep(0.105, 0.095, round_);
	if (max(seen.a, halo) < 0.45 || is_through(at, CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0))) {
		discard;
	}
	float open_ = min(seen.b * 2.0, 1.0);
	vec3 n = vec3((seen.rg * 2.0 - 1.0) * vec2(fract(mine.g * 7.0) >= 0.5 ? -1.0 : 1.0, 1.0), 0.0);
	n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.0));
	vec3 way = HEART - at;
	vec3 out_ = cross(side, vec3(0.0, 1.0, 0.0));
	vec3 light = normalize(vec3(dot(way, side), way.y, dot(way, out_) * sign(dot(out_, CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0) - at))));
	float turned = dot(n, normalize(light + vec3(0.25, 0.1, 0.0))) * 0.5 + 0.5;
	float l = (0.12 + 0.98 * turned * turned) * mix(0.25, 1.0, open_) * mix(0.82, 1.14, mine.g);
	vec3 color = heaven(l * 0.92 * beams(at));
	// Most are in white. Some have a robe that keeps a little gold, rose or blue.
	float hue = fract(mine.g * 13.0);
	vec3 dye = hue < 0.62 ? vec3(1.0) : hue < 0.76 ? vec3(1.0, 0.82, 0.55) : hue < 0.88 ? vec3(1.0, 0.76, 0.72) : vec3(0.7, 0.82, 1.1);
	color *= dye;
	vec3 gold = mix(vec3(0.75, 0.42, 0.1), vec3(2.6, 1.8, 0.8), smoothstep(0.35, 1.0, 1.0 - abs(round_ - 0.06) * 12.0)) * (0.75 + 0.25 * sin(atan(cell.y - head.y, cell.x - head.x) * 18.0));
	color = mix(gold, color, smoothstep(0.35, 0.65, seen.a));
	float far = distance(CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0), at);
	color = mix(color, vec3(1.25, 1.12, 0.95), (1.0 - exp(-max(far - 35.0, 0.0) * 0.0032)) * 0.28);
	vec3 night = LAPIS * (0.08 + 0.26 * turned) * open_;
	ALBEDO = mix(night, color, lit);
}
