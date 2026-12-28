shader_type spatial;
// Drifts of coins. The picture lies on the world from above, twice, and changes from one to the other along whole
// coins so that it doesn't repeat. A point's red says how deep the coins lie there, in tenths of a meter: where that
// is less than a coin's own height in the picture, there is no coin and the floor shows. Green is shade.
#include "b13_glint.gdshaderinc"
#include "res://game/finale/finale_detail.gdshaderinc"

uniform sampler2D coin_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D coin_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D coin_orm : repeat_enable, filter_linear_mipmap_anisotropic; // Open, rough, high.
uniform vec3 tint : source_color = vec3(1.0);
uniform float glint = 1.0;

const float SHARP = 0.45; // Coins farther off may glitter a little rather than melt into sand.

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 n = normalize(facing + vec3(0.0, 1e-5, 0.0));
	vec2 a = at.xz * 1.02 + n.xz * 0.0;
	vec2 b = mat2(vec2(0.891, 0.454), vec2(-0.454, 0.891)) * at.xz * 0.94 + vec2(0.37, 0.61);
	vec3 orm = textureGrad(coin_orm, a, dFdx(a) * SHARP, dFdy(a) * SHARP).rgb;
	float wander = sin(at.x * 1.7 + sin(at.z * 1.1) * 1.6) * sin(at.z * 1.45 + sin(at.x * 0.8) * 1.9);
	bool other = wander + (orm.b - 0.5) * 0.7 > 0.0;
	vec2 uv = other ? b : a;
	if (other) {
		orm = textureGrad(coin_orm, b, dFdx(b) * SHARP, dFdy(b) * SHARP).rgb;
	}
	vec3 color = textureGrad(coin_color, uv, dFdx(uv) * SHARP, dFdy(uv) * SHARP).rgb;
	vec2 bump = textureGrad(coin_normal, uv, dFdx(uv) * SHARP, dFdy(uv) * SHARP).xy * 2.0 - 1.0;
	bump.y = -bump.y;
	if (other) {
		bump = bump * mat2(vec2(0.891, 0.454), vec2(-0.454, 0.891));
	}
	float deep = COLOR.r;
	if (deep < 0.30 && orm.b * 0.30 > deep) {
		discard;
	}
	float far = distance(at, CAMERA_POSITION_WORLD);
	// Farther off a coin is smaller than a dot, and what is left is a softer gleam.
	float close = 1.0 - smoothstep(7.0, 30.0, far);
	vec3 bent = normalize(n + vec3(bump.x, 0.0, bump.y) * mix(0.45, 1.0, close));
	float open = orm.r * clamp(COLOR.g, 0.0, 1.0);
	float shine = b13_glint(at, bent, CAMERA_POSITION_WORLD, mix(26.0, 60.0, close));
	ALBEDO = color * tint * (0.85 + 0.25 * wander * 0.5);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	AO = open;
	AO_LIGHT_AFFECT = 0.5;
	METALLIC = 0.25;
	ROUGHNESS = orm.g;
	SPECULAR = 0.6;
	EMISSION = (color * color * 1.6 + color * 0.5) * vec3(1.0, 0.84, 0.58) * shine * open * glint * mix(1.3, 2.6, close);
}
