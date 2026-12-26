shader_type spatial;
// Angels that sink into the flower and rise again to the light, like bees.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "d95.gdshaderinc"

uniform sampler2D pictures : filter_linear_mipmap, repeat_disable;
uniform float day = 1.0;

varying vec3 at;
varying flat float lit;
varying flat float seed;

vec3 flight(vec4 mine, float key, float t) {
	vec3 foot = petal_at(mine.x, mine.y, mine.z, 0.86) + vec3(0.0, 1.6, 0.0);
	float a = key * 40.0;
	vec3 top = HEART + vec3(cos(a) * (20.0 + 12.0 * key), -4.0 + 7.0 * sin(a * 3.0), sin(a) * (20.0 + 12.0 * key));
	float s = 0.5 - 0.5 * cos(t * 6.28318);
	vec3 way = mix(foot, top, s);
	vec3 across = normalize(cross(top - foot, vec3(0.0, 1.0, 0.0)) + vec3(1e-12));
	way += across * sin(t * 6.28318) * (7.0 + 9.0 * key) + vec3(0.0, sin(t * 6.28318 * 3.0 + a) * 1.6, 0.0);
	return way;
}

void vertex() {
	// INSTANCE_CUSTOM: place on the spiral, turn, u, phase. COLOR: seed, nothing, size / 8.
	vec4 mine = INSTANCE_CUSTOM;
	seed = COLOR.r;
	float t = fract(TIME * (0.018 + 0.014 * seed) + mine.w);
	vec3 here = flight(mine, seed, t);
	vec3 next = flight(mine, seed, t + 0.004);
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	vec3 to_eye = normalize(eye - here);
	vec3 way = next - here;
	// Upright, and leaning the way they fly.
	vec3 up = vec3(0.0, 1.0, 0.0) + 0.7 * normalize(way + 0.0001);
	up = normalize(up - to_eye * dot(up, to_eye));
	vec3 side = cross(up, to_eye);
	float beat = 1.0 + 0.09 * sin(TIME * 5.0 + seed * 70.0);
	// One after another they go into the light, and grow small there.
	lit = smoothstep(0.0, 0.35, smoothstep(0.25, 0.9, opened) * day * 1.35 - seed);
	at = here + (side * VERTEX.x * beat + up * VERTEX.y) * COLOR.b * 8.0 * lit;
	VERTEX = at;
	UV = (vec2(3.0, 1.0) + UV) / vec2(4.0, 2.0);
}

void fragment() {
	vec4 seen = texture(pictures, UV);
	if (seen.a < 0.5 || is_through(at, CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0))) {
		discard;
	}
	float wing = step(0.5, seen.b);
	float open_ = clamp((seen.b - wing * 0.5) * 2.05, 0.0, 1.0);
	open_ = mix(open_, max(open_, 0.6), wing); // Between robe and wing the picture blends to a wing without light.
	vec3 n = vec3((seen.rg * 2.0 - 1.0) , 0.0);
	n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.0));
	float turned = dot(n, normalize(vec3(0.3, 0.75, 0.5))) * 0.5 + 0.5;
	float l = turned * mix(0.3, 1.05, open_);
	ALBEDO = mix(heaven(0.22 + 0.68 * l), mix(vec3(0.3, 0.13, 0.05), vec3(1.9, 1.3, 0.62), l * l), wing) * mix(vec3(1.3, 1.0, 0.6), vec3(1.0), lit);
}
