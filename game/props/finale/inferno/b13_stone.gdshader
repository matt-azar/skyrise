shader_type spatial;
// Whatever stands on B13, in stone with some gold left on it. A crowd's own data say how much of
// the two lights reaches each, how light it is and how much gold it kept. Alone it uses `seen`.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_three.gdshaderinc"
#include "res://game/finale/finale_clouds.gdshaderinc"
#include "b13_wheel.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D coin_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // Where the points' alpha is 0.
uniform float carved = 0.0; // 1 for people and beasts, which have the marks of figure_carving.gdshaderinc.
uniform vec3 color : source_color = vec3(0.4, 0.37, 0.33);
uniform vec3 leaf : source_color = vec3(0.52, 0.38, 0.15);
uniform float rock = 0.0; // How much of the rock's picture it has.
uniform float gilt = 0.2; // How much leaf is left, from 0 to 1.
uniform float metal = 0.0; // 1 is gold all through.
uniform bool many = false;
uniform bool below_wheel = true; // The wheel itself has no shadow on it.
uniform vec2 seen = vec2(1.0, 0.0);
uniform float rim = 0.25;
uniform float bounce = 1.3;

varying vec3 own;
varying vec3 at;
varying vec3 facing;
varying flat vec4 mine;
varying vec3 carved_at;
varying vec3 carved_normal;
varying float shape;
varying flat mat3 turn;

void vertex() {
	mine = many ? INSTANCE_CUSTOM : vec4(seen, 0.5, gilt);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = VERTEX + (many ? mine.z * 37.0 : 0.0);
	carved_at = VERTEX;
	carved_normal = NORMAL;
	shape = figure_open(NORMAL, UV2, CUSTOM0.xy).w;
	turn = mat3(MODEL_MATRIX);
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float openness = COLOR.r;
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	vec3 w = three_sides(normalize(carved_normal));
	bvec3 shown = three_shown(w);
	vec3 p = own / 1.7;
	vec3 picture = three(rock_color, p, w, shown);
	vec2 bump = three(rock_normal, p, w, shown).xy * 2.0 - 1.0;
	vec3 side = normalize(cross(n, abs(n.y) < 0.9 ? vec3(0, 1, 0) : vec3(1, 0, 0)) + vec3(1e-12));
	vec3 bent = normalize(n + (side * bump.x + cross(n, side) * bump.y) * mix(0.6 - 0.4 * carved, 1.0, rock));
	float soft = clouds(own * 4.0).x * 0.55 + clouds(own * 15.0).y * 0.3 + clouds(own * 41.0).z * 0.15;
	float gray = dot(picture, vec3(0.333));
	vec3 stone = color * mix(0.7, 1.25, soft) * mix(1.0, 0.35 + gray * 6.0, max(rock, 0.45 - 0.2 * carved)) * mix(0.75, 1.3, mine.z);
	// Leaf stays in the folds, where hands never wore it away.
	float left = smoothstep(0.0, 0.16, soft - 0.72 + mine.w * 0.62 + (0.75 - openness) * 0.25 * step(0.01, mine.w));
	left = max(max(left * step(0.01, mine.w), 1.0 - COLOR.a), metal * smoothstep(0.08, 0.35, soft));
	vec3 base = mix(stone, leaf * mix(0.55, 1.35, soft), left) * mix(0.25, 1.0, openness);
	float worn = 1.0;
	if (carved > 0.5) {
		base = figure_worked(base, carved_at, normalize(FRONT_FACING ? carved_normal : -carved_normal), turn, openness, shape, distance(CAMERA_POSITION_WORLD, at), mine.z, bent, worn);
	}
	if (COLOR.a < 0.99) {
		vec3 c = own * 1.2;
		vec3 coins = three(coin_color, c, w, shown);
		base = mix(base, coins * vec3(0.95, 0.88, 0.7), 1.0 - COLOR.a);
	}
	float passes = below_wheel && finale_key_a.w > 0.0 ? wheel_passes(at, finale_key_a.xyz, wheel_way()) : 1.0;
	vec2 lit = vec2(mine.x * passes, mine.y);
	vec3 light = finale_light(at, bent, openness, lit, 0.15);
	light += wheel_bounce(at, bent, openness) * bounce;
	if (below_wheel) {
		light += finale_key_a_color.rgb * vec3(1.0, 0.72, 0.36) * wheel_gleam(at) * 0.16 * clamp(dot(bent, normalize(wheel_at - at)), 0.0, 1.0);
	}
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 way = normalize(finale_key_a.xyz - at);
	vec3 way_b = normalize(finale_key_b.xyz - at);
	float shiny = pow(max(dot(bent, normalize(view + way)), 0.0), mix(18.0, 34.0, left)) * lit.x;
	float shiny_b = pow(max(dot(bent, normalize(view + way_b)), 0.0), 20.0) * lit.y * exp(-distance(at, finale_key_b.xyz) * 0.08);
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0) * smoothstep(-0.2, 0.5, dot(n, way));
	ALBEDO = base;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	AO = openness;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = mix(0.85, 0.45, left);
	SPECULAR = 0.3;
	EMISSION = base * light + openness * (finale_key_a_color.rgb * (shiny * mix(1.0, 1.3 * worn, carved) * mix(vec3(0.05), leaf * 2.4, left) + edge * rim * (lit.x * 0.8 + 0.2 * mine.x + 0.06) * mix(color, leaf, left))
			+ finale_key_b_color.rgb * shiny_b * mix(vec3(0.03), leaf * 1.5, left));
}
