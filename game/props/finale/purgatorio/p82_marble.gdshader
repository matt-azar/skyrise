shader_type spatial;
// Made by tools/finale/p82_shaders.py from purgatorio_marble.gdshader. Don't edit it.
// The marble of the mountain of Purgatorio: finale_rock.gdshader with beds that slope a little, a different
// warmth in each, dark thin joints between them and gray weather streaks down the cliffs. The second
// texture (grass, sand) shows where the paint is 0, and gathers along the joints and on flat places.
#include "res://game/finale/finale_light.gdshaderinc"
#include "p82_smoke.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // Where the paint is 0.
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 second_tint : source_color = vec4(1.0);
uniform float bright = 1.0; // Lifts a dark texture.
uniform float meters = 3.0; // How wide the texture is.
uniform float second_meters = 2.0;
uniform float depth = 1.0;
uniform float second_depth = 1.0; // Of that, where the second texture shows.
uniform float roughness : hint_range(0.0, 1.0) = 0.9;
uniform float second_roughness : hint_range(0.0, 1.0) = 0.9;
uniform vec2 seen = vec2(0.0); // Of the key lights, at least. For loose stones, which have no shadows painted in.
uniform float bed = 1.7; // How thick the beds are. 0 has none, for floors and carved work.
uniform float joints = 1.0;
uniform float weather = 1.0;
uniform float growth = 0.5; // How much of the second texture creeps in beyond the paint.
uniform vec3 warm : source_color = vec3(0.93, 0.80, 0.64);
uniform vec3 cold : source_color = vec3(0.70, 0.71, 0.75);
uniform float shine = 0.0; // Wet or polished: the keys glint on it.

uniform float slabs = 0.0; // Flagstones on level ground.

varying vec3 place;
varying vec3 facing;

vec3 three(sampler2D from, vec3 p, vec3 w) {
	return texture(from, p.zy).rgb * w.x + texture(from, p.xz).rgb * w.y + texture(from, p.xy).rgb * w.z;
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
	// A wider, turned copy hides that the texture repeats.
	vec3 near = three(rock_color, p, w);
	vec3 far = three(rock_color, p.zxy * 0.23 + 0.37, w.zxy);
	vec3 color = near * mix(vec3(0.75), vec3(1.35), dot(far, vec3(0.333))) * tint.rgb * bright;
	vec2 bump_x = texture(rock_normal, p.zy).xy * 2.0 - 1.0;
	vec2 bump_y = texture(rock_normal, p.xz).xy * 2.0 - 1.0;
	vec2 bump_z = texture(rock_normal, p.xy).xy * 2.0 - 1.0;
	float wide = dot(far, vec3(0.333));
	float joint = 0.0;
	float wall = 1.0 - smoothstep(0.45, 0.8, abs(n.y));
	if (bed > 0.0) {
		float layer = (place.y + place.x * 0.05 - place.z * 0.03 + (wide - 0.5) * 0.9 + (near.g - 0.6) * 0.12) / bed;
		float which = floor(layer);
		float into = layer - which;
		float kind = fract(sin(which * 12.9898) * 43758.55);
		float half_ = abs(fract(layer * 3.0 + kind) - 0.5) * 2.0; // Fainter beds inside each.
		joint = smoothstep(0.055, 0.0, min(into, 1.0 - into)) * joints * wall;
		color *= mix(vec3(1.0), mix(cold, warm, kind) * 1.28, 0.55);
		color *= 1.0 - 0.12 * smoothstep(0.86, 1.0, half_) * wall * joints;
		color *= 1.0 - 0.6 * joint;
	}
	vec2 run = w.x > w.z ? place.zy : place.xy;
	float streak = texture(rock_color, run * vec2(0.31, 0.035)).g * texture(rock_color, run * vec2(0.083, 0.011) + 0.4).g;
	color *= mix(vec3(1.0), vec3(0.60, 0.61, 0.66), smoothstep(0.52, 0.30, streak) * wall * weather * 0.8);
	float creep = growth * (joint * 0.45 + smoothstep(0.55, 0.9, n.y) * 0.35 * (1.0 - COLOR.r * 0.6) + (0.5 - wide) * 0.5);
	float second = 1.0 - smoothstep(0.35, 0.65, COLOR.a + (dot(near, vec3(0.333)) - 0.4) * 0.5 - creep);
	vec3 bent = n + depth * mix(1.0, second_depth, second) * (vec3(0.0, bump_x.y, bump_x.x) * w.x + vec3(bump_y.x, 0.0, bump_y.y) * w.y + vec3(bump_z.x, bump_z.y, 0.0) * w.z);
	bent = normalize(bent);
	color = mix(color, three(second_color, place / second_meters, w) * second_tint.rgb, second);
	if (slabs > 0.0) {
		// Old flagstones, laid in rows, with grass in the joints and bare rock where they are worn away.
		vec2 g = place.xz - smoke_base.xz + 0.05 * vec2(sin(place.z * 1.7), sin(place.x * 2.1));
		float row = floor(g.x / 1.25);
		float shift = fract(sin(row * 41.7) * 913.3);
		float long_ = mix(1.35, 2.2, fract(shift * 7.7));
		float number = floor(g.y / long_ + shift);
		vec2 in_ = vec2(g.x / 1.25 - row, g.y / long_ + shift - number);
		vec2 off = min(in_, 1.0 - in_) * vec2(1.25, long_);
		float own = fract(sin(row * 12.9 + number * 78.2) * 43758.5);
		float worn_ = smoothstep(0.30, 0.52, wide + 0.10 * own) * smoothstep(0.80, 0.93, n.y) * slabs;
		float gap = smoothstep(0.075, 0.018, min(off.x, off.y) + (near.g - 0.6) * 0.09) * worn_;
		float brink = smoothstep(0.16, 0.05, min(off.x, off.y)) * worn_;
		color *= mix(vec3(1.0), mix(vec3(0.80, 0.76, 0.74), vec3(1.10, 1.05, 0.96), own), worn_ * (1.0 - second) * 0.8);
		color *= 1.0 - 0.16 * brink * (1.0 - second);
		vec3 moss = three(second_color, place / second_meters, w) * second_tint.rgb * 0.55;
		color = mix(color, mix(color * 0.42, moss, smoothstep(0.35, 0.65, fract(own * 5.3 + wide))), gap * (1.0 - second));
		bent = normalize(bent - vec3((in_.x > 0.5 ? -1.0 : 1.0) * step(off.x, off.y), 0.0, (in_.y > 0.5 ? -1.0 : 1.0) * step(off.y, off.x)) * brink * 0.18);
	}
	vec2 reaches = max(COLOR.gb, seen);
	vec3 light = finale_light(place, bent, COLOR.r, reaches, 0.12);
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	vec3 way = normalize(finale_key_a.w < 0.0 ? finale_key_a.xyz : finale_key_a.xyz - place);
	float glint = pow(max(dot(bent, normalize(view + way)), 0.0), 40.0) * shine * reaches.x * exp(-distance(CAMERA_POSITION_WORLD, place) * 0.09);
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = mix(roughness, second_roughness, second);
	SPECULAR = 0.3;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = color * light + finale_key_a_color.rgb * glint;
	float clear_ = 1.0;
	EMISSION *= smoke_shade(place);
	if (smoke_thick > 0.001) {
		vec4 smoke = smoke_between(CAMERA_POSITION_WORLD, place, smoke_grain(FRAGCOORD.xy));
		EMISSION += color * smoke_lit(place, bent, CAMERA_POSITION_WORLD) * COLOR.r;
		float kept = smoke.a;
		clear_ = smoke.a;
		ALBEDO *= smoke.a;
		SPECULAR *= smoke.a;
		EMISSION = EMISSION * kept + smoke.rgb;
	}
	FOG = smoke_haze(distance(CAMERA_POSITION_WORLD, place), clear_);
}
