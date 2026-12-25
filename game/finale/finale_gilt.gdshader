shader_type spatial;
// Paradiso's stone, for land carved by tools/finale/rock.py: a plain stone with gold or silver
// leaf on it where the points' alpha is 1. It takes the same values as finale_rock.gdshader:
// `rock_color` and `tint` are the stone, `second_tint` is the color of the leaf.
#include "finale_light.gdshaderinc"

uniform sampler2D rock_color : source_color, hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(0.02, 0.055, 0.27, 1.0);
uniform vec4 second_tint : source_color = vec4(0.95, 0.6, 0.18, 1.0);
uniform vec4 under : source_color = vec4(0.32, 0.07, 0.03, 1.0); // The red clay below the leaf, where it has worn.
uniform float bright = 1.0;
uniform float meters = 3.0;
uniform float depth = 0.4;
uniform float roughness : hint_range(0.0, 1.0) = 0.4;
uniform float second_meters = 0.32; // How wide one leaf is.
uniform float worn : hint_range(0.0, 1.0) = 0.25;
uniform float shine = 0.6;
uniform vec2 seen = vec2(0.0); // Of the key lights, at least. For things without shadows painted in.
uniform vec3 glow : source_color = vec3(0.0); // Light from inside, for a level that brightens.

varying vec3 place;
varying vec3 facing;

vec3 three(sampler2D from, vec3 p, vec3 w) {
	return texture(from, p.zy).rgb * w.x + texture(from, p.xz).rgb * w.y + texture(from, p.xy).rgb * w.z;
}

vec3 chance(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 p = place / meters;
	vec3 near = three(rock_color, p, w);
	vec3 far = three(rock_color, p.zxy * 0.23 + 0.37, w.zxy);
	vec3 stone = near * mix(vec3(0.8), vec3(1.25), dot(far, vec3(0.333))) * tint.rgb * bright;
	vec2 bump_x = texture(rock_normal, p.zy).xy * 2.0 - 1.0;
	vec2 bump_y = texture(rock_normal, p.xz).xy * 2.0 - 1.0;
	vec2 bump_z = texture(rock_normal, p.xy).xy * 2.0 - 1.0;
	vec3 bump = vec3(0.0, bump_x.y, bump_x.x) * w.x + vec3(bump_y.x, 0.0, bump_y.y) * w.y + vec3(bump_z.x, bump_z.y, 0.0) * w.z;
	// Each leaf lies a little differently, and laps over the one beside it.
	vec2 flat_ = (w.x > w.y && w.x > w.z ? place.zy : w.y > w.z ? place.xz : place.xy) / second_meters;
	vec2 leaf = floor(flat_ + vec2(floor(flat_.y) * 0.37, 0.0));
	vec2 on = fract(flat_ + vec2(floor(flat_.y) * 0.37, 0.0));
	float soft = clamp(1.4 - fwidth(flat_.x) * 2.0 - fwidth(flat_.y) * 2.0, 0.0, 1.0); // Far away the leaves run together.
	vec3 own = mix(vec3(0.5), chance(leaf), soft);
	float lap = smoothstep(0.05, 0.0, min(on.x, on.y)) * soft;
	float grain = dot(near, vec3(0.333)) * 0.6 + dot(far, vec3(0.333)) * 0.4;
	float gold = smoothstep(0.4, 0.6, COLOR.a + (grain - 0.5) * 0.25);
	float rubbed = smoothstep(0.62, 0.95, own.z * 0.35 + lap * 0.45 + (1.0 - grain) * 0.35 + (COLOR.r - 0.6) * 0.35) * worn;
	vec3 metal = mix(second_tint.rgb * mix(0.82, 1.12, own.x), under.rgb, rubbed);
	vec3 bent = normalize(n + bump * depth * mix(1.0, 0.45, gold) + (own - 0.5) * 0.12 * gold);
	vec3 color = mix(stone, metal, gold);

	vec2 reaches = max(COLOR.gb, seen);
	vec3 light = finale_light(place, bent, COLOR.r, reaches, 0.15);
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	vec3 mirrored = mix(finale_ground.rgb * 0.5, finale_sky.rgb * 1.5, smoothstep(-0.25, 0.75, reflect(-view, bent).y));
	vec3 way_a = normalize(finale_key_a.w < 0.0 ? finale_key_a.xyz : finale_key_a.xyz - place);
	vec3 way_b = normalize(finale_key_b.w < 0.0 ? finale_key_b.xyz : finale_key_b.xyz - place);
	float spot_a = pow(max(dot(bent, normalize(view + way_a)), 0.0), mix(60.0, 26.0, gold)) * reaches.x * mix(0.25, 1.5, gold);
	float spot_b = pow(max(dot(bent, normalize(view + way_b)), 0.0), mix(60.0, 26.0, gold)) * reaches.y * mix(0.25, 1.5, gold);
	float edge = pow(1.0 - clamp(dot(bent, view), 0.0, 1.0), 4.0);
	vec3 gleam = finale_key_a_color.rgb * spot_a + finale_key_b_color.rgb * spot_b + mirrored * mix(edge * 0.6, 0.9, gold) * COLOR.r;
	ALBEDO = color * mix(1.0, 0.3, gold);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = mix(roughness, 0.35, gold);
	METALLIC = gold * 0.7 * (1.0 - rubbed);
	SPECULAR = 0.25;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = color * light * mix(1.0, 0.42, gold) + mix(vec3(1.0), color, gold) * gleam * shine + glow * color * COLOR.r;
}
