// The light on level 83: the colonnade's shadows, worked out for wherever the sun is. Include it after
// finale_light.gdshaderinc. The numbers are those of tools/finale/land/p83.py.

const float P83_FLOOR = 344.0; // How high the level lies in the building.
const float P83_AT = 39.3; // The columns' distance from the middle.
const float P83_FIRST = 118.0; // Degrees. There are 13, 4 apart.
const float P83_LAST = 166.0;
const float P83_TALL = 5.6;

// How much of the sun comes between the columns to a place, from 0 to 1.
float p83_bars(vec3 at) {
	float around = degrees(atan(-at.z, at.x));
	around += around < 0.0 ? 360.0 : 0.0;
	float r = length(at.xz);
	vec3 way = finale_key_a.xyz;
	if (around < 95.0 || around > 190.0 || r > P83_AT || way.y < 0.0) {
		return 1.0;
	}
	float level = max(length(way.xz), 0.001);
	vec2 d = way.xz / level;
	float b = dot(at.xz, d);
	float far = -b + sqrt(max(b * b - r * r + P83_AT * P83_AT, 0.0));
	vec2 there = at.xz + d * far;
	float where = degrees(atan(-there.y, there.x));
	where += where < 0.0 ? 360.0 : 0.0;
	float over = at.y - P83_FLOOR + far * way.y / level;
	float soft = 0.015 + far * 0.010;
	float near = clamp(round((where - P83_FIRST) / 4.0) * 4.0 + P83_FIRST, P83_FIRST, P83_LAST);
	float aside = abs(where - near) * 0.01745 * P83_AT * max(dot(there / P83_AT, d), 0.05);
	float column = smoothstep(0.30 - soft, 0.30 + soft, aside);
	float beam = 1.0 - smoothstep(P83_TALL - soft, P83_TALL + soft, over) * (1.0 - smoothstep(P83_TALL + 0.78 - soft, P83_TALL + 0.78 + soft, over));
	float ends = smoothstep(P83_FIRST - 1.8, P83_FIRST - 1.4, where) * (1.0 - smoothstep(P83_LAST + 1.4, P83_LAST + 1.8, where));
	return mix(1.0, over < P83_TALL + 0.2 ? min(column, beam) : beam, ends);
}

// The sun and moon that the white pavement throws back at the wall.
vec3 p83_bounce(vec3 at, vec3 n) {
	vec2 out_ = normalize(at.xz + vec2(1e-12));
	float near_floor = exp(-max(at.y - P83_FLOOR, 0.0) * 0.42);
	vec3 back = finale_key_a_color.rgb * max(finale_key_a.y, 0.0) * smoothstep(-0.25, 0.3, dot(out_, finale_key_a.xz))
			+ finale_key_b_color.rgb * max(finale_key_b.y, 0.0) * smoothstep(-0.25, 0.3, dot(out_, finale_key_b.xz));
	return back * vec3(1.0, 0.93, 0.82) * near_floor * (0.62 - 0.38 * n.y) * 0.20;
}
