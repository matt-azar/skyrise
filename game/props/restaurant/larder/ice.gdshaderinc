// Where every point of a carved piece of ice is. The shape is a picture: how far the ice
// reaches from the middle, a column for each direction and a row for each height.

uniform sampler2D shape : filter_nearest, repeat_disable, hint_default_white;
uniform float tall = 0.3;
uniform float hollow = 0.0; // 0 to 1: how much of the cup has been melted out.
uniform float cup = 0.062;
uniform float cup_from = 0.52; // Where the cup's floor is, as a part of the height.
uniform float cup_deep = 0.2;
uniform float melted = 0.0;
uniform vec3 tint : source_color = vec3(0.66, 0.83, 0.88);

varying float reach;
varying float inner;
varying vec3 place;
varying vec2 grid;

float read(ivec2 cell, ivec2 size) {
	cell.x = (cell.x + size.x) % size.x;
	cell.y = clamp(cell.y, 0, size.y - 1);
	float here = texelFetch(shape, cell, 0).r;
	if (melted > 0.0) { // Edges go first.
		float round_it = 0.0;
		for (int i = -2; i <= 2; i++) {
			round_it += texelFetch(shape, ivec2((cell.x + i + size.x) % size.x, cell.y), 0).r;
			round_it += texelFetch(shape, ivec2(cell.x, clamp(cell.y + i, 0, size.y - 1)), 0).r;
		}
		here = mix(here, round_it / 10.0, min(melted * 1.6, 1.0)) * (1.0 - 0.35 * melted);
	}
	return here;
}

void vertex() {
	ivec2 size = textureSize(shape, 0);
	float up = UV.y;
	reach = read(ivec2(int(round(UV.x * float(size.x))), int(round(up * float(size.y - 1)))), size);
	inner = hollow > 0.0 ? hollow * cup * sqrt(clamp((up - cup_from) / cup_deep, 0.0, 1.0)) : 0.0;
	float r = reach;
	if (UV2.x > 1.5) {
		r = mix(inner, max(reach, inner), UV2.y);
	} else if (UV2.x > 0.5) {
		r = inner;
	}
	float turn = UV.x * TAU;
	place = vec3(sin(turn) * r, up * tall * (1.0 - 0.3 * melted), cos(turn) * r);
	grid = vec2(UV.x * float(size.x), up * float(size.y - 1));
	VERTEX = place;
	NORMAL = vec3(sin(turn), 0.0, cos(turn));
}

float random(vec3 at) {
	return fract(sin(dot(at, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float cloud(vec3 p) {
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	vec3 c = floor(p);
	vec2 e = vec2(0.0, 1.0);
	return mix(
		mix(mix(random(c), random(floor(c + e.yxx + 0.5)), f.x), mix(random(floor(c + e.xyx + 0.5)), random(floor(c + e.yyx + 0.5)), f.x), f.y),
		mix(mix(random(floor(c + e.xxy + 0.5)), random(floor(c + e.yxy + 0.5)), f.x), mix(random(floor(c + e.xyy + 0.5)), random(floor(c + e.yyy + 0.5)), f.x), f.y), f.z);
}
