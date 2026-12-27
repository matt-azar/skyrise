shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// Spun sugar on a cone: layers around a soft shape, each drawn only where a fiber runs.
#include "food_bites.gdshaderinc"
uniform vec3 color : source_color = vec3(0.95, 0.6, 0.7);
uniform float size = 0.1; // The widest part, in meters.
uniform float low = 0.1;
uniform float high = 0.3;
uniform float fuzz = 0.02;
uniform float lumps[16];
varying float layer;
varying vec3 spot;

float chance(vec3 p) { return fract(sin(dot(p, vec3(41.3, 289.1, 117.7))) * 43758.5); }

float cloud(vec3 p) {
	vec3 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(mix(chance(i), chance(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(chance(floor(i + vec3(0, 1, 0) + 0.5)), chance(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
		mix(mix(chance(floor(i + vec3(0, 0, 1) + 0.5)), chance(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(chance(floor(i + vec3(0, 1, 1) + 0.5)), chance(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

vec3 surface(float a, float t) {
	float angle = a * TAU;
	float place = fract(a) * 16.0;
	int from = int(place);
	float lump = mix(lumps[from % 16], lumps[(from + 1) % 16], smoothstep(0.0, 1.0, fract(place)));
	float soft = 1.0 + 0.06 * sin(angle * 3.0 + t * 5.0) + 0.05 * sin(angle * 5.0 - t * 9.0 + 1.3) + 0.035 * sin(angle * 8.0 + t * 17.0);
	float far = 0.004 + size * pow(max(sin(PI * pow(t, 0.9)), 0.0), 0.52) * soft * (1.0 + lump);
	float y = mix(low, high, t);
	vec2 way = vec2(sin(angle), cos(angle));
	far = max(bitten(far, y, way), far * 0.3);
	return vec3(way.x * far, y, way.y * far);
}

void vertex() {
	layer = INSTANCE_CUSTOM.x;
	vec3 here = surface(UV.x, UV.y);
	vec3 round_ = surface(UV.x + 0.01, UV.y) - surface(UV.x - 0.01, UV.y);
	vec3 up = surface(UV.x, min(UV.y + 0.02, 0.995)) - surface(UV.x, max(UV.y - 0.02, 0.005));
	vec3 out_ = cross(round_, up);
	NORMAL = length(out_) > 1e-9 ? normalize(out_) : vec3(0.0, UV.y > 0.5 ? 1.0 : -1.0, 0.0);
	VERTEX = here + NORMAL * layer * fuzz;
	spot = VERTEX;
}

void fragment() {
	// Fibers wind around the cone at two slants.
	float turn = atan(spot.x, spot.z);
	float drift = 0.007 * sin(turn * 2.0 + spot.y * 20.0) + 0.004 * sin(turn * 5.0);
	float wound = cloud(vec3(spot.x * 45.0, (spot.y + drift) * 300.0, spot.z * 45.0));
	float across = cloud(vec3(spot.x * 60.0, (spot.y - drift * 2.5) * 190.0 + 40.0, spot.z * 60.0));
	float tuft = cloud(spot * 55.0);
	float fiber = max(wound, across) * 0.75 + tuft * 0.35;
	if (layer > 0.01 && fiber < mix(0.4, 0.92, layer)) {
		discard;
	}
	float deep = 1.0 - layer;
	vec3 base = mix(color, vec3(1.0, 0.97, 0.94), 0.2 + 0.4 * layer);
	ALBEDO = base * mix(0.42 + 0.5 * fiber, 1.0, layer);
	EMISSION = color * 0.05 * (0.4 + layer);
	ROUGHNESS = 1.0;
	BACKLIGHT = color * 0.35;
}
