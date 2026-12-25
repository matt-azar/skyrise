shader_type spatial;
// Tombs, lids and the people in them: burnt stone, lit by the fires around and by the one inside, and red hot
// at the edges. With `many`, each copy's custom data is where its own fire is, from the level's origin, and
// w holds how hot it is (whole twentieths) and how strong the fire is (half of the rest).
render_mode cull_disabled;
#include "b15_fire.gdshaderinc"
#include "res://game/finale/finale_three.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float carved = 0.0; // 1 for people and beasts, which have the marks of figure_carving.gdshaderinc.
uniform vec3 color : source_color = vec3(0.4, 0.36, 0.33);
uniform float meters = 0.9;
uniform float depth = 0.5;
uniform float soot : hint_range(0.0, 1.0) = 0.6;
uniform float rim = 0.0;
uniform vec4 own = vec4(0.0); // As the custom data, for a single one.
uniform float wide = 1.0; // How much farther than a tomb its fire reaches.
uniform bool many = false;
uniform vec2 seen = vec2(0.6, 0.0);
uniform float shut : hint_range(0.0, 1.0) = 0.0; // Nothing reaches it any more.

const float LOW_ROUGH = 9.0; // How far off the picture of bumps is read on Low, in meters.

varying vec3 at;
varying vec3 facing;
varying flat vec4 mine;
varying flat float tone;
varying vec3 carved_at;
varying vec3 carved_normal;
varying float shape;
varying flat mat3 turn;


void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	mine = many ? INSTANCE_CUSTOM : own;
	tone = many ? fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 43758.5) : 0.5;
	carved_at = VERTEX;
	carved_normal = NORMAL;
	// The last value of figure_open(). The rest isn't needed, and there are many points.
	shape = 0.0;
	if (carved > 0.5) {
		vec2 packed = UV2 * 2.0 - 1.0;
		shape = dot(packed, packed) > 1.0816 ? 0.0 : CUSTOM0.x * 2.0 - 1.0;
	}
	turn = mat3(MODEL_MATRIX);
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	vec3 w = three_sides(normalize(carved_normal));
	bvec3 shown = three_shown(w);
	vec3 p = (carved_at + tone * 7.0) / meters;
	float away = distance(CAMERA_POSITION_WORLD, at);
	float grain;
	float cloudy;
	if (finale_detail > 0.0) {
		grain = dot(three(rock_color, p, w, shown), vec3(0.333));
		cloudy = dot(three(rock_color, p.zxy * 0.27 + 0.4, w.zxy, shown.zxy), vec3(0.333));
	} else {
		float pixel = away * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * meters);
		grain = dot(b15_soft_three(rock_color, p, w, pixel), vec3(0.333));
		cloudy = dot(b15_soft_three(rock_color, p.zxy * 0.27 + 0.4, w.zxy, pixel * 0.27), vec3(0.333));
	}
	// On Low only near things are rough, and on people the marks are enough.
	float rough = finale_detail > 0.0 ? depth : carved > 0.5 ? 0.0 : depth * smoothstep(LOW_ROUGH, LOW_ROUGH * 0.6, away);
	if (finale_detail > 0.0 || carved < 0.5 && b15_within(away, LOW_ROUGH)) {
		vec3 bump = three(rock_normal, p, w, shown) * 2.0 - 1.0;
		vec3 side = normalize(cross(n, abs(n.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)) + vec3(1e-12));
		n = normalize(n + (side * bump.x + cross(n, side) * bump.y) * rough);
	}
	float open = COLOR.r;
	vec3 stone = color * mix(0.75, 1.2, tone) * (0.45 + 1.0 * grain) * (0.5 + 0.9 * cloudy) * mix(0.4, 1.0, open);
	if (carved > 0.5) {
		float worn;
		stone = figure_worked(stone * 1.25, carved_at, normalize(FRONT_FACING ? carved_normal : -carved_normal), turn, open, shape, away, tone, n, worn);
		// The red light flattens them, so their own shadows and the soot are deeper.
		stone *= mix(0.22, 1.35, smoothstep(0.25, 0.95, open)) * mix(1.0, 0.3, smoothstep(0.34, 0.46, cloudy + (1.0 - worn) * 0.12));
	}
	// Its own fire. It stands above the rim, so the outside of the walls stays dark.
	float hot = floor(mine.w) / 20.0;
	float fire = fract(mine.w) * 2.0;
	vec3 way = mine.xyz + origin - at;
	float far = length(way) / wide;
	float near = 0.0;
	if (fire > 0.0 && far < 3.6) {
		float beat = 1.0 + 0.16 * sin(TIME * 9.0 + tone * 40.0) + 0.1 * sin(TIME * 15.7 + tone * 90.0);
		near = fire * fires * beat * clamp((dot(n, way / max(far * wide, 0.01)) + 0.25) / 1.25, 0.0, 1.0) / (0.2 + far * far) * smoothstep(3.6, 1.2, far) * mix(0.55, 1.0, open);
	}
	// Soot where the flames lick, on what faces them.
	stone *= 1.0 - soot * smoothstep(0.25, 0.8, cloudy + 0.35 * clamp(near, 0.0, 1.0)) * 0.55;
	vec4 there = b15_there(at);
	vec3 light = mix(finale_ground.rgb, finale_sky.rgb, n.y * 0.5 + 0.5) * open * open;
	if (seen.x > 0.0) {
		light += finale_key(finale_key_a, finale_key_a_color.rgb, at, n, 0.15) * seen.x;
	}
	if (seen.y > 0.0) {
		light += finale_key(finale_key_b, finale_key_b_color.rgb, at, n, 0.15) * seen.y;
	}
	light += b15_light_of(there, at, n, open) + b15_red(near * 0.9) * near * 3.6;
	if (rim > 0.0) {
		float edge = pow(1.0 - clamp(dot(n, (CAMERA_POSITION_WORLD - at) / max(away, 0.001)), 0.0, 1.0), 3.0) * rim;
		light += b15_red(0.6) * edge * (there.w + fire * 0.5) * open;
	}
	float glowing = hot <= 0.0 ? 0.0 : COLOR.g * hot * smoothstep(0.28, 0.75, cloudy * 0.6 + grain * 0.5 + 0.08 * sin(TIME * 1.3 + tone * 30.0));
	ALBEDO = stone * (1.0 - shut);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	AO = open;
	AO_LIGHT_AFFECT = 0.6;
	EMISSION = (stone * light + vec3(1.0, 0.105, 0.012) * glowing * glowing * 1.5 * fires) * (1.0 - shut);
}
