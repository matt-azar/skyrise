shader_type spatial;
// Souls and leaves that go round in the shaft. The custom data of each has how far from the middle
// it flies, how high, a number of its own, and where on the way round it began. `turned` is how far
// the storm has turned, which B11Wind counts, so that it can slow down.
render_mode cull_disabled, skip_vertex_transform;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"
#include "b11_core.gdshaderinc"

uniform vec3 color : source_color = vec3(0.6);
uniform vec3 haze : source_color = vec3(0.62, 0.6, 0.7);
uniform float turned = 0.0;
uniform bool leaves = false; // They flutter, and each has a speed of its own.
uniform bool along = false; // Large ones that fly up along the ledge, close to it. Then the second number is over the ledge.
uniform float streams = 0.0; // How much cloth and hair move, which is whatever is behind the feet.

const float START = 3.490659; // These two are the same as in b11_wind.gd.
const float SLOPE = 0.0144033; // Meters down for each degree.

varying vec3 at;
varying vec3 facing;
varying vec3 own; // Where a point is on the figure itself, for its carving.
varying vec3 own_facing;
varying float shape;
varying float trails; // Cloth and hair behind are darker than the bodies.

void vertex() {
	vec4 way = INSTANCE_CUSTOM;
	vec3 home = MODEL_MATRIX[3].xyz;
	mat3 lean = mat3(MODEL_MATRIX);
	vec3 p = VERTEX;
	own = VERTEX;
	own_facing = NORMAL;
	shape = along ? figure_open(NORMAL, UV2, CUSTOM0.xy).w : 0.0;
	float behind = max(-0.55 - p.z, 0.0);
	p.xy += vec2(0.6, 1.0) * sin(TIME * 7.0 + p.z * 4.2 + way.z * 40.0) * behind * 0.09 * streams;
	if (leaves) {
		float spin = TIME * (3.0 + way.z * 9.0) + way.w * 50.0;
		p = mat3(vec3(cos(spin), sin(spin), 0.0), vec3(-sin(spin), cos(spin), 0.0), vec3(0.0, 0.0, 1.0)) * p;
	}
	trails = leaves ? 0.0 : smoothstep(0.0, 0.9, behind);
	p = lean * p;
	vec3 n = lean * NORMAL;
	float wave = sin(TIME * (0.5 + way.z * 0.4) + way.z * 40.0);
	float turn = way.w * TAU - turned * (leaves ? 0.9 + 1.5 * way.z : 1.0);
	float out_ = way.x + wave * (leaves ? 0.9 : 0.22);
	float height = way.y + sin(TIME * 0.7 + way.z * 70.0) * (leaves ? 1.4 : 0.2);
	if (along) {
		float degrees = mod(way.w * 660.0 - turned * 63.0, 660.0) - 110.0;
		float there = smoothstep(-110.0, -40.0, degrees) * (1.0 - smoothstep(490.0, 550.0, degrees));
		turn = START + radians(degrees);
		out_ = mix(3.0, out_, there);
		height -= degrees * SLOPE;
		p *= there;
	}
	float c = cos(turn);
	float s = sin(turn);
	mat3 heading = mat3(vec3(-c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, -c)); // The way they fly.
	facing = normalize(heading * n);
	at = home + vec3(c * out_, height, s * out_) + heading * p;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = mat3(VIEW_MATRIX) * facing;
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 way = core_way(at);
	vec3 stone = color;
	if (along) { // These come close enough to see how they were cut.
		vec3 side = normalize(own_facing);
		vec3 cut = side;
		float gloss;
		float metal = 0.0;
		stone = figure_carving(color, 0.2, COLOR.r, shape, own, vec3(0.0, 1.0, 0.0), distance(CAMERA_POSITION_WORLD, at), 0.0, cut, gloss, metal) * 1.25;
		n = normalize(n + (cut - side) * 0.8);
	}
	vec3 base = stone * mix(0.22, 1.0, COLOR.r) * mix(vec3(1.0), vec3(0.3, 0.28, 0.33), trails);
	vec3 light = finale_light(at, n, COLOR.r, vec2(0.22, 0.0), 0.0) + core_light(at, n, way);
	light /= 1.0 + light * 0.28;
	ALBEDO = base;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	EMISSION = base * light + core_rim(n, view, way) * color * COLOR.r * 1.1;
	// Mist lies between us and those far away.
	float far = smoothstep(9.0, 34.0, distance(CAMERA_POSITION_WORLD, at)) * 0.55;
	EMISSION = mix(EMISSION, haze * finale_key_b_color.rgb * 0.2, far);
	ALBEDO *= 1.0 - far;
}
