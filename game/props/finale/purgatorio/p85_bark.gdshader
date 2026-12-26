shader_type spatial;
// Trunks and boughs. UV runs round and along them in meters. For the tree that grows, UV2 holds
// when each part comes out, and how thick the wood is there, so that it can come out of its own middle.
#include "res://game/finale/finale_light.gdshaderinc"
#include "p85_sun.gdshaderinc"
#include "p85_bend.gdshaderinc"

uniform sampler2D bark_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 moss : source_color = vec3(0.20, 0.23, 0.07);
uniform float gray = 0.4; // How much of the picture's own color is taken out.
uniform float bright = 1.0;
uniform float depth = 1.2;
uniform float mossy = 0.35;
uniform float wet_below = -99.0; // Darker under this height, from the floor.
uniform float grow = 9.0;
uniform bool many = false; // Each has its own time, in INSTANCE_CUSTOM.

varying vec3 at;
varying vec3 facing;
varying float fresh;
varying float unborn;

void vertex() {
	float size = smoothstep(0.0, 0.30, grow * 1.32 - UV2.x);
	unborn = grow < 8.0 && size < 0.002 ? 1.0 : 0.0;
	if (grow < 8.0) { // Slender at first.
		size *= UV2.y > 0.03 ? mix(0.13, 1.0, smoothstep(0.16, 0.85, grow)) : 1.0;
	}
	VERTEX -= NORMAL * UV2.y * (1.0 - size) * step(grow, 8.0);
	fresh = grow > 8.0 ? 0.0 : 1.0 - size;
	if (many && grow < 8.0) {
		size = smoothstep(0.0, 0.09, grow - INSTANCE_CUSTOM.w);
		VERTEX *= size;
		fresh = 1.0 - size;
	}
	if (arch != 0.0) {
		vec2 turn;
		VERTEX = bend_down(VERTEX, turn);
		NORMAL = bend_way(NORMAL, turn);
		TANGENT = bend_way(TANGENT, turn);
		BINORMAL = bend_way(BINORMAL, turn);
	}
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	if (unborn > 0.0) {
		discard;
	}
	vec3 paint = texture(bark_color, UV).rgb;
	paint = mix(paint, vec3(dot(paint, vec3(0.33))), gray) * tint * bright;
	vec3 bump = texture(bark_normal, UV).xyz;
	vec2 way = (bump.xy * 2.0 - 1.0) * depth;
	vec3 n = normalize(TANGENT * way.x + BINORMAL * way.y + NORMAL);
	vec3 bent = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 flat_ = normalize(facing);
	float open = COLOR.r;
	float patch_ = texture(bark_color, at.xz * 0.21 + at.y * 0.13).g;
	float growth = smoothstep(0.35, 0.8, bent.y * 0.45 + patch_ + 0.12) * mossy * COLOR.g * 2.2;
	paint = mix(paint, moss * (0.5 + paint.g * 1.4), clamp(growth, 0.0, 0.85));
	paint = mix(paint, vec3(0.30, 0.36, 0.12), clamp(fresh * 1.1, 0.0, 0.8)); // Young wood is green.
	float wet = 1.0 - smoothstep(wet_below, wet_below + 0.25, at.y - sun_origin.y);
	paint *= mix(1.0, 0.55, wet);
	float seen = sunlight(at + flat_ * 0.02, 0.07, 1);
	float onto = clamp((dot(bent, sun_way) + 0.12) / 1.12, 0.0, 1.0);
	vec3 light = mix(finale_ground.rgb, finale_sky.rgb, bent.y * 0.5 + 0.5) * open * open;
	light += finale_key_a_color.rgb * seen * onto + finale_key_b_color.rgb * max(dot(bent, finale_key_b.xyz), 0.0) * open;
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float edge = pow(1.0 - clamp(dot(flat_, view), 0.0, 1.0), 3.0);
	ALBEDO = paint;
	NORMAL = n;
	ROUGHNESS = mix(0.9, 0.35, wet);
	SPECULAR = 0.2;
	AO = open;
	EMISSION = paint * light + finale_key_a_color.rgb * seen * edge * 0.05 * max(dot(-view, sun_way), 0.0)
			+ finale_key_a_color.rgb * seen * wet * pow(max(dot(bent, normalize(view + sun_way)), 0.0), 50.0) * 0.4;
}
