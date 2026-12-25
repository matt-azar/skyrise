shader_type spatial;
// Angels that sink into the flower and rise again to the light, like bees.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "d95.gdshaderinc"

uniform sampler2D pictures : filter_linear_mipmap, repeat_disable;
uniform float day = 1.0;

varying vec3 at;
varying flat float lit;
varying flat float seed;

vec3 flight(vec4 mine, float many, float key, float t) {
	vec3 foot = petal_at(mine.x, mine.y, many, mine.z, 0.86) + vec3(0.0, 1.6, 0.0);
	float a = key * 40.0;
	vec3 top = HEART + vec3(cos(a) * 14.0, -3.0 + 6.0 * sin(a * 3.0), sin(a) * 14.0);
	float s = 0.5 - 0.5 * cos(t * 6.28318);
	vec3 way = mix(foot, top, s);
	vec3 across = normalize(cross(top - foot, vec3(0.0, 1.0, 0.0)));
	way += across * sin(t * 6.28318) * (7.0 + 9.0 * key) + vec3(0.0, sin(t * 6.28318 * 3.0 + a) * 1.6, 0.0);
	return way;
}

void vertex() {
	// INSTANCE_CUSTOM: whorl, turn, u, phase. COLOR: seed, many / 32, size / 8.
	vec4 mine = INSTANCE_CUSTOM;
	seed = COLOR.r;
	float t = fract(TIME * (0.018 + 0.014 * seed) + mine.w);
	vec3 here = flight(mine, COLOR.g * 32.0, seed, t);
	vec3 next = flight(mine, COLOR.g * 32.0, seed, t + 0.004);
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	vec3 to_eye = normalize(eye - here);
	vec3 way = next - here;
	way = normalize(way - to_eye * dot(way, to_eye) + 0.0001);
	vec3 side = cross(to_eye, way); // The picture flies to its right.
	side *= side.y < 0.0 ? -1.0 : 1.0;
	float beat = 1.0 + 0.09 * sin(TIME * 5.0 + seed * 70.0);
	at = here + (way * VERTEX.x + side * VERTEX.y * beat) * COLOR.b * 8.0;
	lit = smoothstep(0.25, 0.9, opened) * day;
	VERTEX = at;
	UV = (vec2(3.0, 1.0) + vec2(1.0 - UV.x, UV.y)) / vec2(4.0, 2.0); // In the picture they fly to the left.
}

void fragment() {
	vec4 seen = texture(pictures, UV);
	if (seen.a < 0.4 || lit < 0.02 + dice(floor(FRAGCOORD.xy)) * 0.9 || is_through(at, CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0))) {
		discard;
	}
	float wing = step(0.5, seen.b);
	float open_ = clamp((seen.b - wing * 0.5) * 2.05, 0.0, 1.0);
	vec3 n = vec3((seen.rg * 2.0 - 1.0) * vec2(-1.0, 1.0), 0.0);
	n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.0));
	float turned = dot(n, normalize(vec3(0.3, 0.75, 0.5))) * 0.5 + 0.5;
	float l = turned * mix(0.3, 1.05, open_);
	ALBEDO = mix(heaven(l * 1.05), mix(vec3(0.3, 0.1, 0.03), vec3(2.6, 1.55, 0.5), l * l), wing);
}
