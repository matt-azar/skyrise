shader_type spatial;
// The globe of coral. Insects past counting go over it, each a speck of light, and build.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "deep_water.gdshaderinc"

uniform float work = 0.2; // How hard they are at it
uniform float course = -1.0; // The row now being laid, from -1 at the foot to 1 at the top

varying vec3 world;
varying vec3 spot;
varying vec3 way_up;
varying vec3 lit;
varying vec3 haze;
varying float far;

void vertex() {
	spot = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way_up = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 lean;
	lit = lit_by(world, way_up, lean);
	vec3 to = world - CAMERA_POSITION_WORLD;
	far = length(to);
	haze = air(CAMERA_POSITION_WORLD, to / max(far, 0.001), far);
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float insects(vec3 at, float size) {
	vec3 p = at * size;
	vec3 cell = floor(p);
	float n = hash(cell);
	vec3 walk = vec3(hash(cell + 3.0), hash(cell + 5.0), hash(cell + 9.0));
	walk = 0.5 + 0.32 * sin(TIME * (0.3 + 0.9 * n) + walk * TAU);
	float d = length(fract(p) - walk);
	return smoothstep(0.24, 0.02, d) * step(0.35, n) * (0.6 + 0.4 * sin(TIME * 2.0 * n + n * 40.0));
}

void fragment() {
	vec3 normal = normalize(way_up);
	float high = COLOR.a;
	vec3 base = COLOR.rgb * COLOR.rgb * (0.5 + 0.9 * texture(grain, spot.xy * 1.9 + spot.z).r);
	vec3 way = normalize(spot);
	float row = (way.y - course) * 7.0;
	row = exp(-row * row);
	float many = insects(spot, 13.0) + 0.7 * insects(spot + 3.7, 23.0);
	vec3 tone = mix(vec3(0.10, 0.62, 0.60), vec3(0.75, 0.30, 0.62), 0.5 + 0.5 * sin(spot.y * 3.0 + spot.x * 2.0));
	vec3 color = base * (lit * 1.3 + tone * (0.02 + 0.10 * work + 0.5 * row * work) * (0.3 + high));
	color += tone * many * (0.35 + 0.9 * work + 3.0 * row * work) * (0.35 + 0.65 * high) * 0.55;
	color += tone * 0.05 * pow(1.0 - abs(dot(normal, normalize(CAMERA_POSITION_WORLD - world))), 3.0) * (0.4 + work);
	ALBEDO = dither(color * kept(far) + haze, FRAGCOORD.xy);
}
