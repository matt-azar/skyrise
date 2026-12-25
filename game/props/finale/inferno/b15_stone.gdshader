shader_type spatial;
// Tombs, lids and the people in them: burnt stone, lit by the fires around and by the one inside, and red hot
// at the edges. With `many`, each copy's custom data is where its own fire is, from the level's origin, and
// w holds how hot it is (whole twentieths) and how strong the fire is (half of the rest).
render_mode cull_disabled;
#include "b15_fire.gdshaderinc"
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

varying vec3 at;
varying vec3 facing;
varying vec3 solid;
varying flat vec4 mine;
varying flat float tone;
varying vec3 carved_at;
varying vec3 carved_normal;
varying float shape;
varying flat mat3 turn;

vec3 three(sampler2D from, vec3 p, vec3 w) {
	return texture(from, p.zy).rgb * w.x + texture(from, p.xz).rgb * w.y + texture(from, p.xy).rgb * w.z;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	mine = many ? INSTANCE_CUSTOM : own;
	tone = many ? fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 43758.5) : 0.5;
	solid = VERTEX + tone * 7.0;
	carved_at = VERTEX;
	carved_normal = NORMAL;
	shape = figure_open(NORMAL, UV2, CUSTOM0.xy).w;
	turn = mat3(MODEL_MATRIX);
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	vec3 w = pow(abs(normalize(carved_normal)), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 p = solid / meters;
	float grain = dot(three(rock_color, p, w), vec3(0.333));
	float cloudy = dot(three(rock_color, p.zxy * 0.27 + 0.4, w.zxy), vec3(0.333));
	vec3 bump = three(rock_normal, p, w) * 2.0 - 1.0;
	vec3 side = normalize(cross(n, abs(n.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)) + vec3(1e-12));
	n = normalize(n + (side * bump.x + cross(n, side) * bump.y) * depth);
	float open = COLOR.r;
	vec3 stone = color * mix(0.75, 1.2, tone) * (0.45 + 1.0 * grain) * (0.5 + 0.9 * cloudy) * mix(0.4, 1.0, open);
	if (carved > 0.5) {
		float worn;
		stone = figure_worked(stone * 1.25, carved_at, normalize(FRONT_FACING ? carved_normal : -carved_normal), turn, open, shape, distance(CAMERA_POSITION_WORLD, at), tone, n, worn);
		// The red light flattens them, so their own shadows and the soot are deeper.
		stone *= mix(0.22, 1.35, smoothstep(0.25, 0.95, open)) * mix(1.0, 0.3, smoothstep(0.34, 0.46, cloudy + (1.0 - worn) * 0.12));
	}
	// Its own fire. It stands above the rim, so the outside of the walls stays dark.
	float hot = floor(mine.w) / 20.0;
	float fire = fract(mine.w) * 2.0;
	vec3 way = mine.xyz + origin - at;
	float far = length(way) / wide;
	float beat = 1.0 + 0.16 * sin(TIME * 9.0 + tone * 40.0) + 0.1 * sin(TIME * 15.7 + tone * 90.0);
	float near = fire * fires * beat * clamp((dot(n, way / max(far * wide, 0.01)) + 0.25) / 1.25, 0.0, 1.0) / (0.2 + far * far) * smoothstep(3.6, 1.2, far) * mix(0.55, 1.0, open);
	// Soot where the flames lick, on what faces them.
	stone *= 1.0 - soot * smoothstep(0.25, 0.8, cloudy + 0.35 * clamp(near, 0.0, 1.0)) * 0.55;
	vec3 light = finale_light(at, n, open, seen, 0.15) + b15_light(at, n, open) + b15_red(near * 0.9) * near * 3.6;
	float edge = pow(1.0 - clamp(dot(n, normalize(CAMERA_POSITION_WORLD - at)), 0.0, 1.0), 3.0) * rim;
	light += b15_red(0.6) * edge * (b15_there(at).w + fire * 0.5) * open;
	float glowing = COLOR.g * hot * smoothstep(0.28, 0.75, cloudy * 0.6 + grain * 0.5 + 0.08 * sin(TIME * 1.3 + tone * 30.0));
	ALBEDO = stone * (1.0 - shut);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	AO = open;
	AO_LIGHT_AFFECT = 0.6;
	EMISSION = (stone * light + vec3(1.0, 0.105, 0.012) * glowing * glowing * 1.5 * fires) * (1.0 - shut);
}
