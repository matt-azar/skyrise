shader_type spatial;
// Those who lie in the dust. It has settled on their backs, and hides where they touch the ground.
render_mode cull_disabled;
#include "p84.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"

uniform vec3 color : source_color = vec3(0.78, 0.72, 0.64);
uniform vec3 settled : source_color = vec3(0.80, 0.75, 0.68);
uniform float dusty = 1.0;
uniform float roughness = 0.7;
uniform float metal = 0.0;
uniform vec2 seen = vec2(1.0); // Of the two key lights. A crowd has its own for each.
uniform bool crowd = false;
uniform float rim = 0.35;
uniform float lies_low = 1.0; // 1 for what lies in the dust, which hides its lower edge.
// Gold that spreads from a place, for the reliefs. xyz in the model, w how far.
uniform vec4 gilded = vec4(0.0, 0.0, 0.0, -1.0);

uniform float cope = 0.0; // 1 for the pope: the embroidered bands of his cope are dull gold. As in mantle() of tools/finale/figures/p84.py.

varying float raised_; // How raised or hollow the carving is.
varying vec3 carved_facing;
varying vec3 at;
varying vec3 own;
varying vec3 facing;
varying vec4 mine;

void vertex() {
	own = VERTEX;
	raised_ = figure_open(NORMAL, UV2, CUSTOM0.xy).w;
	carved_facing = NORMAL;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	mine = crowd ? INSTANCE_CUSTOM : vec4(seen, 0.5, 1.0);
}

void fragment() {
	float open_ = COLOR.r;
	vec3 normal = normalize(FRONT_FACING ? facing : -facing);
	vec2 lit = mine.rg * vec2(p84_last(at.y - base), 1.0);
	float soft = p84_cloud(own.xz * 9.0 + own.y * 7.0 + mine.b * 40.0) * 0.6 + p84_cloud(own.xy * 31.0 + own.z * 23.0) * 0.4;
	float away = distance(CAMERA_POSITION_WORLD, at);
	bool plain = finale_detail < 0.25 && away > 6.0; // On Low what is too fine to see from there is left out.
	float vein = plain ? 0.02 : smoothstep(0.05, 0.0, abs(p84_clouds(own.xz * 2.6 + own.y * 2.0 + mine.b * 9.0) - 0.5)) * 0.14;
	vec3 stone = color * mix(0.82, 1.12, soft) * mix(0.85, 1.12, mine.b) * (1.0 - vein * 0.5);
	vec3 up_ = normalize(vec3(MODEL_MATRIX[0].y, MODEL_MATRIX[1].y, MODEL_MATRIX[2].y));
	vec3 cut = normalize(FRONT_FACING ? carved_facing : -carved_facing);
	float polish_ = 1.0;
	float metal_ = 0.0;
	stone = figure_carving(stone, 0.3, open_, raised_, own, up_, away, mine.b, cut, polish_, metal_);
	normal = normalize(mat3(MODEL_MATRIX) * cut);
	float grain = plain ? 0.5 : p84_cloud(own.xz * 70.0 + own.y * 50.0);
	float lies = smoothstep(0.35, 0.95, normal.y + (soft - 0.5) * 0.7 + (grain - 0.5) * 0.35) * smoothstep(0.35, 0.75, open_ + 0.15);
	float buried = lies_low * smoothstep(0.17, 0.02, own.y + (soft - 0.5) * 0.08);
	stone = mix(stone, settled * mix(0.85, 1.1, grain), lies * 0.75 * dusty);
	stone = mix(stone, vec3(0.33, 0.295, 0.27) * mix(0.8, 1.15, grain), buried); // The same as the ground there.
	float gold = smoothstep(gilded.w, gilded.w - 0.35, distance(own, gilded.xyz) + (soft - 0.5) * 0.3) * step(0.0, gilded.w);
	stone = mix(stone, vec3(0.95, 0.58, 0.18) * mix(0.8, 1.15, soft), gold);
	if (cope > 0.0 && own.z < 0.46) {
		float s = clamp((0.5 - own.z) / 1.95, 0.0, 1.0);
		float half_ = 0.17 + 0.33 * pow(abs(sin(clamp(s / 0.10, 0.0, 1.0) * PI * 0.5)), 0.8) + 0.36 * pow(abs(s), 1.5);
		half_ *= 1.0 - 0.16 * pow(clamp((s - 0.86) / 0.14, 0.0, 1.0), 2.2);
		float v = clamp((own.x - 0.022 * sin(s * 11.0 + 2.0) * own.x * abs(own.x) / (half_ * half_)) / half_, -1.0, 1.0);
		s = (0.515 - 0.05 * v * v - own.z) / (2.035 - 0.19 * v * v);
		float edge = min((1.0 - abs(v)) * half_, (1.0 - s) * 2.0);
		float bands = max(smoothstep(0.052, 0.042, abs(edge - 0.075)), smoothstep(0.058, 0.048, abs(own.x)));
		bands *= smoothstep(0.0, 0.3, normal.y) * (1.0 - lies * 0.45) * mix(0.55, 1.0, grain) * cope;
		stone = mix(stone, vec3(0.62, 0.41, 0.15), bands * 0.85);
		gold = max(gold, bands * 0.45);
	}
	ALBEDO = stone * mix(0.6, 1.0, open_);
	AO = open_;
	AO_LIGHT_AFFECT = 0.6;
	METALLIC = max(metal, gold * 0.6);
	ROUGHNESS = mix(clamp(roughness + (1.0 - open_) * 0.2, 0.05, 1.0), 0.32, gold);
	SPECULAR = 0.35;
	vec3 light = finale_light(at, normal, open_, lit, 0.22) + p84_warm(at, normal) * open_ * 1.3;
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float edge = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 3.0);
	vec3 along = finale_key(finale_key_a, finale_key_a_color.rgb, at, normal, 0.6) * lit.r + finale_key(finale_key_b, finale_key_b_color.rgb, at, normal, 0.6) * lit.g;
	vec3 mirrored = mix(finale_ground.rgb, finale_sky.rgb * 1.6, smoothstep(-0.3, 0.6, reflect(-view, normal).y));
	float shiny = max(metal, gold);
	vec3 way = normalize(finale_key_a.xyz);
	float spot = pow(max(dot(normal, normalize(view + way)), 0.0), 40.0) * shiny * lit.r;
	EMISSION = ALBEDO * light * (1.0 - shiny * 0.35) + along * edge * rim * open_ * ALBEDO * 2.0 + stone * (mirrored * 0.9 + finale_key_a_color.rgb * spot) * shiny * open_
			+ vec3(1.0, 0.78, 0.45) * gloria * (edge * 1.1 + 0.05) * open_;
}
