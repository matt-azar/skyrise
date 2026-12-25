shader_type spatial;
// The people, trees and beasts of B16, drawn as crowds. Each has its share of the two key lights in its custom data.
// Like figure_stone.gdshader, and the falling fire lights them too.
render_mode cull_disabled;
#include "b16_fire.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform float carved = 0.0; // 1 for people and beasts, which have the marks of figure_carving.gdshaderinc.
uniform vec3 color : source_color = vec3(0.7, 0.65, 0.58);
uniform vec3 second : source_color = vec3(0.3, 0.25, 0.2); // Hair, feathers.
uniform float two = 0.0; // The points' green says which is which.
uniform float roughness : hint_range(0.0, 1.0) = 0.8;
uniform float rim = 0.42;
uniform float grainy = 0.3;
uniform float bark = 0.0; // Long furrows.
uniform float burnt = 0.0; // How much the fire has marked them, each differently.

varying vec3 at;
varying vec3 facing;
varying vec3 inside;
varying vec2 seen;
varying float who;
varying vec3 carved_at;
varying vec3 carved_normal;
varying float shape;
varying flat mat3 turn;

float cloud3(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	float low = floor(p.y);
	float f = fract(p.y);
	return mix(f_cloud(p.xz + low * 17.3), f_cloud(p.xz + (low + 1.0) * 17.3), f * f * (3.0 - 2.0 * f));
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	inside = VERTEX + MODEL_MATRIX[3].xyz * 0.37;
	seen = INSTANCE_CUSTOM.xy;
	carved_at = VERTEX;
	carved_normal = NORMAL;
	shape = figure_open(NORMAL, UV2, CUSTOM0.xy).w;
	turn = mat3(MODEL_MATRIX);
	who = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 43758.55);
}

void fragment() {
	float open = COLOR.r;
	float soft = cloud3(inside * 5.0) * 0.6 + cloud3(inside * 23.0) * 0.4;
	float furrow = cloud3(inside * vec3(26.0, 3.5, 26.0)) * 0.65 + cloud3(inside * vec3(60.0, 9.0, 60.0)) * 0.35;
	vec3 base_ = mix(color, second, two * smoothstep(0.35, 0.65, COLOR.g));
	base_ *= mix(1.0 - grainy, 1.0 + grainy, mix(soft, furrow, bark)) * mix(0.35, 1.0, open);
	if (burnt > 0.0) {
		float other = fract(who * 17.3);
		vec3 skin = mix(vec3(0.62, 0.33, 0.22), vec3(0.34, 0.25, 0.21), other) * mix(0.55, 1.15, who);
		float soot = smoothstep(0.42, 0.66, cloud3(inside * 2.6 + who * 9.0) * 0.7 + cloud3(inside * 9.0) * 0.3 + (who - 0.5) * 0.25);
		float raw = smoothstep(0.60, 0.72, cloud3(inside * 4.1 + 5.0)) * (1.0 - soot);
		base_ *= mix(vec3(1.0), mix(skin, vec3(0.10, 0.075, 0.065), soot * 0.85) + vec3(0.30, 0.03, 0.01) * raw, burnt);
	}
	vec3 normal = normalize(FRONT_FACING ? facing : -facing);
	normal = normalize(normal + (vec3(soft, furrow, cloud3(inside * 31.0 + 9.0)) - 0.5) * mix(0.22, 0.7, bark));
	float worn = 0.0;
	if (carved > 0.5) {
		base_ = figure_worked(base_ * 1.2, carved_at, normalize(FRONT_FACING ? carved_normal : -carved_normal), turn, open, shape, distance(CAMERA_POSITION_WORLD, at), who, normal, worn);
	}
	vec3 light = finale_light(at, normal, open, seen, 0.15) + fire_light(at, normal, TIME).rgb * (0.4 + 0.6 * open);
	// Those in the river are lit by it from below.
	float r = distance(at.xz, vec2(0.0, MIDDLE));
	float y = at.y - base;
	light += vec3(1.0, 0.12, 0.03) * 0.30 * smoothstep(11.0, 7.5, abs(r - 127.0)) * exp(-max(y + 0.7, 0.0) * 1.1) * (0.55 - 0.45 * normal.y);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float edge = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 3.0);
	float wet = smoothstep(-0.35, -0.65, y) * smoothstep(9.0, 8.0, abs(r - 127.0));
	ALBEDO = base_ * mix(vec3(1.0), vec3(0.4, 0.08, 0.06), wet);
	AO = open;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = roughness;
	SPECULAR = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	EMISSION = ALBEDO * light + finale_key_a_color.rgb * rim * (1.0 - 0.6 * burnt) * edge * seen.x * open * base_;
}
