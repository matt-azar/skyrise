shader_type spatial;
// Made by tools/finale/p82_shaders.py from figure_stone.gdshader. Don't edit it.
// Carved figures. The points' colors hold how open each place is, UV2 which way it is open, and CUSTOM0 how raised it is.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p82_smoke.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"

uniform vec3 color : source_color = vec3(0.7, 0.65, 0.58);
uniform vec3 glow : source_color = vec3(0.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.75;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float veins : hint_range(0.0, 1.0) = 0.25;
uniform vec2 seen = vec2(1.0); // How much of the level's two key lights reaches it.
uniform float shine = 0.0; // Polished or gilded: it mirrors what is above and below, and the first key light.
uniform float rim = 0.0; // Light along the outline, as in an engraving.
uniform float through = 0.12; // Light that goes a little way into the stone, and softens where shadow begins.
uniform float depth : hint_range(0.0, 1.0) = 0.85; // How dark a figure's own shadows are.
uniform float differ : hint_range(0.0, 1.0) = 1.0; // How much each of a crowd has its own tint and wear.

varying vec3 place;
varying vec3 at;
varying vec3 facing;
varying vec3 open_way;
varying float shape;
varying flat mat3 turn; // In fragment() the matrix lacks the turn of each of a crowd.
varying flat vec4 own; // Dice for each of a crowd.

void vertex() {
	float n = float(INSTANCE_ID);
	own = fract(sin(vec4(n + 1.0) * vec4(12.9898, 78.233, 37.719, 4.581)) * 43758.5453);
	place = VERTEX;
	turn = mat3(MODEL_MATRIX);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
	vec4 open_ = figure_open(NORMAL, UV2, CUSTOM0.xy);
	open_way = turn * open_.xyz;
	shape = open_.w;
}

vec3 lit_by(vec4 key, vec3 light, vec3 body, vec3 open_side, vec3 normal, vec3 view, float openness, float gloss, float sharp, vec3 mirror) {
	vec3 way = key.w < 0.0 ? key.xyz : key.xyz - at;
	float far = length(way);
	way /= max(far, 0.001);
	float falls = key.w < 0.0 ? 1.0 : pow(clamp(1.0 - pow(abs(far / max(key.w, 0.01)), 2.0), 0.0, 1.0), 2.0);
	float reached = mix(1.0, figure_reached(open_side, openness, way), depth);
	float straight = dot(normal, way);
	vec3 lit = clamp((vec3(straight) + through * vec3(1.3, 1.0, 0.8)) / (1.0 + through), 0.0, 1.0);
	float glint = pow(max(dot(normal, normalize(view + way)), 0.0), sharp) * (sharp + 8.0) * 0.04;
	return light * falls * reached * (body * lit + mirror * glint * gloss * clamp(straight * 5.0, 0.0, 1.0));
}

void fragment() {
	vec4 smoke = vec4(0.0, 0.0, 0.0, 1.0);
	if (smoke_thick > 0.001) {
		smoke = smoke_between(CAMERA_POSITION_WORLD, at, smoke_grain(FRAGCOORD.xy));
	}
	if (finale_detail < 0.25 && smoke.a + fwidth(smoke.a) < 0.006) {
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		ROUGHNESS = 1.0;
		EMISSION = smoke.rgb;
	} else {
		float openness = COLOR.r;
		float far = distance(CAMERA_POSITION_WORLD, at);
		vec3 view = (CAMERA_POSITION_WORLD - at) / max(far, 0.001);
		vec3 normal = normalize(FRONT_FACING ? facing : -facing);
		vec3 smooth_ = normal;
		float gloss;
		float metallic = metal;
		vec3 up = normalize(vec3(turn[0].y, turn[1].y, turn[2].y));
		vec3 tint = color * (1.0 + (own.x - 0.5) * 0.44 * differ) * (vec3(1.0) + (own.y - 0.5) * differ * vec3(0.10, 0.0, -0.12));
		vec3 body = figure_carving(tint, veins, openness, shape, place, up, far, own.z * differ, normal, gloss, metallic);
		normal = normalize(turn * normal);
		smooth_ = normalize(turn * smooth_);
		vec3 open_side = figure_side(open_way, smooth_);
		float dull = clamp(roughness + (1.0 - gloss) * 0.3, 0.08, 1.0);
		float sharp = 2.0 / (dull * dull * dull * dull) + 1.0;
		vec3 mirror = mix(vec3(0.05), body * 1.5, metallic) + shine * 0.35 * tint;
		vec3 bare = body * (1.0 - metallic * 0.6);
		// From all around, and least where the figure is in its own way.
		vec3 from = normalize(mix(normal, open_side, 0.45));
		vec3 light = mix(finale_ground.rgb, finale_sky.rgb, from.y * 0.5 + 0.5) * openness * openness * bare;
		light += lit_by(finale_key_a, finale_key_a_color.rgb * seen.x, bare, open_side, normal, view, openness, gloss, min(sharp, 160.0), mirror);
		light += lit_by(finale_key_b, finale_key_b_color.rgb * seen.y, bare, open_side, normal, view, openness, gloss, min(sharp, 160.0), mirror);
		// What it mirrors, most along the outline.
		float edge = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 4.0);
		vec3 mirrored = mix(finale_ground.rgb, finale_sky.rgb, smoothstep(-0.35, 0.45, reflect(-view, normal).y)) * openness;
		float polish = (1.0 - dull) * (1.0 - dull);
		light += mirrored * gloss * (mix(vec3(0.04), body * 1.4, metallic) + edge * 0.5) * max(polish, metallic * 0.6);
		light += mirrored * gloss * tint * shine;
		float outline = pow(1.0 - clamp(dot(smooth_, view), 0.0, 1.0), 3.0);
		ALBEDO = body;
		NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
		AO = openness;
		AO_LIGHT_AFFECT = 0.6;
		ROUGHNESS = dull;
		METALLIC = metallic;
		SPECULAR = 0.35;
		EMISSION = glow * openness + light + finale_key_a_color.rgb * rim * outline * seen.x * openness * color;
		EMISSION *= smoke_shade(at);
		if (smoke_thick > 0.001) {
			EMISSION += ALBEDO * smoke_lit(at, normal, CAMERA_POSITION_WORLD) * COLOR.r;
			ALBEDO *= smoke.a;
			SPECULAR *= smoke.a;
			EMISSION = EMISSION * smoke.a + smoke.rgb;
		}
	}
	FOG = smoke_haze(distance(CAMERA_POSITION_WORLD, at), smoke.a);
}
