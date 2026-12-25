shader_type spatial;
// The beach. The sea runs up on it in thin sheets, and wet sand mirrors the sky.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_detail.gdshaderinc"
#include "purgatorio_sky.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D waves : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform float meters = 2.0;
uniform float depth = 0.5;
uniform float wash = 1.0; // Meters a sheet of water runs up.

varying vec3 at;

float swell(vec2 p) {
	return texture(waves, p).b;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float inland = (COLOR.a - 0.5) * 40.0;
	vec2 p = at.xz;
	float far = distance(CAMERA_POSITION_WORLD, at);
	vec3 way = (at - CAMERA_POSITION_WORLD) / far;
	// Where the edge of the water is now. Each stretch of the shore has its own time.
	bool is_low = finale_detail < 0.25; // On Low, what can't show at a place is not read there. High and Medium read it all.
	bool washed = !is_low || inland < 5.0 * max(wash, 1.0); // No sheet of water comes farther up.
	bool damp = !is_low || inland < 17.5; // Beyond, the sand is dry everywhere.
	float stretch = washed ? swell(p * 0.021) * 5.0 + swell(p.yx * 0.09 + 0.3) * 0.9 : 0.0;
	float beat = TIME * 0.42 + stretch;
	float up = 0.5 + 0.5 * sin(beat);
	up = pow(abs(up), 0.7);
	float ragged = damp ? (swell(p * 0.35) - 0.5) * 1.1 : 0.0;
	float torn = washed ? (swell(p * 1.3 + 0.2) - 0.5) * 0.3 : 0.0;
	ragged += torn;
	float edge = mix(-0.5, 2.6, up) * wash + ragged;
	float back = step(cos(beat), 0.0); // It runs out again.
	float under = edge - inland; // Meters behind the edge.
	float film = smoothstep(0.0, 0.12, under);
	float dry = damp ? smoothstep(7.0, 12.5, inland + (is_low ? ragged - torn : ragged) * 2.0 + (swell(p * 0.12) - 0.5) * 6.0) : 1.0;
	float wet = 1.0 - dry;
	// Shallow pools stay in the hollows.
	float pool = damp ? smoothstep(0.54, 0.60, swell(p * 0.13 + 0.6) + (swell(p * 0.6) - 0.5) * 0.08) * smoothstep(12.0, 7.0, inland) * (1.0 - film) : 0.0;
	vec2 ribs = vec2(0.0);
	if (!is_low || far < 24.0) {
		ribs.x = sin(dot(p, vec2(3.1, 5.6)) * 3.0 + swell(p * 0.3) * 9.0) * 0.05 * smoothstep(0.5, 4.0, inland) * (1.0 - pool) * (is_low ? smoothstep(24.0, 14.0, far) : 1.0);
	}
	vec3 grit = texture(rock_color, p / meters).rgb;
	vec3 wide = texture(rock_color, p.yx / meters * 0.17 + 0.4).rgb;
	vec3 color = grit * mix(vec3(0.75), vec3(1.3), wide.g) * tint.rgb;
	color *= mix(1.12, 0.45, wet);
	vec2 bump = vec2(0.0);
	if (!is_low || far < 24.0) {
		bump = (texture(rock_normal, p / meters).xy * 2.0 - 1.0) * depth * mix(1.0, 0.12, wet) * (1.0 - film) * (1.0 - pool) * (is_low ? smoothstep(24.0, 14.0, far) : 1.0);
	}
	vec3 base = normalize(NORMAL * mat3(VIEW_MATRIX));
	vec3 n = normalize(base + vec3(bump.x + ribs.x * 0.5, 0.0, bump.y + ribs.x));
	vec3 light = finale_light(at, n, COLOR.r, COLOR.gb, 0.12);
	// The mirror: sheets of water move a little, wet sand is still.
	float smooth_ = max(film, max(pool, wet * 0.72));
	float mirrors = is_low ? smooth_ * mix(0.03, 1.0, pow(1.0 - clamp(-way.y, 0.0, 1.0), 4.0)) : 1.0; // About how much of the sky comes back.
	bool sees_sky = !is_low || mirrors > 0.03;
	vec2 stir = vec2(0.0);
	if (sees_sky) {
		if (washed) {
			stir += (texture(waves, p * 0.6 + vec2(0.02, 0.05) * TIME).rg - 0.5) * 0.10 * film;
		}
		stir += (texture(waves, p * 0.23).rg - 0.5) * 0.05 * (1.0 - film);
	}
	stir += bump * 0.10;
	vec3 flat_ = normalize(vec3(stir.x, 1.0, stir.y));
	vec3 thrown = reflect(way, flat_);
	thrown.y = abs(thrown.y);
	float slant = 1.0 - max(dot(-way, flat_), 0.0);
	float mirror = mix(0.03, 1.0, pow(abs(slant), 4.0));
	vec3 shown = color * light;
	if (sees_sky) {
		vec3 sky = (is_low ? sky_air(thrown) : purgatorio_sky(thrown, 0.0)) * mix(0.35, 1.0, COLOR.r * COLOR.r);
		float glint = pow(max(dot(thrown, normalize(sun_way)), 0.0), 260.0) * sun_bright * 3.0 * COLOR.g;
		shown = mix(shown, sky + sun_color * glint, mirror * smooth_ * (is_low ? smoothstep(0.03, 0.07, mirrors) : 1.0));
	}
	// Foam: a thin bright line at the edge, and lace that is left behind it.
	if (!is_low || washed && far < 60.0) {
		float line = smoothstep(0.16, 0.0, abs(under - 0.05)) * mix(1.0, 0.35, back);
		float lace = smoothstep(0.62, 0.70, swell(p * 0.9 + vec2(sin(beat) * 0.03)) * 0.65 + swell(p * 2.3) * 0.38) * smoothstep(0.0, 0.3, under) * smoothstep(2.6, 0.4, under) * 0.55;
		float left_ = smoothstep(0.05, 0.0, abs(inland - 2.6 * wash - ragged + 0.1)) * 0.20;
		float foam = clamp(line + lace + left_, 0.0, 1.0) * smoothstep(60.0, 20.0, far);
		vec3 white = (finale_light(at, vec3(0.0, 1.0, 0.0), 1.0, COLOR.gb, 0.3) * 0.75 + sky_air(vec3(0.6, 0.3, 0.3)) * 0.35);
		shown = mix(shown, white, foam * 0.8);
	}
	ALBEDO = mix(color, vec3(0.0), smooth_ * 0.6);
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(n, flat_, smooth_), 0.0)).xyz);
	ROUGHNESS = mix(0.95, 0.12, smooth_);
	SPECULAR = 0.2;
	AO = COLOR.r;
	EMISSION = shown;
}
