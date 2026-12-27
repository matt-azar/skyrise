shader_type spatial;
// The shore, the tower and the landings: wet black stone and mud. Alpha in the points' colors is how much of the baskets' light comes there.
render_mode fog_disabled;
#include "b14_air.gdshaderinc"
#include "res://game/finale/finale_sides.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // Mud, where it is level.
uniform sampler2D second_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 second_tint : source_color = vec4(1.0);
uniform float bright = 1.0;
uniform float meters = 3.0;
uniform float second_meters = 2.0;
uniform float depth = 1.0;
uniform float shine = 1.0;
uniform float roughness = 0.0; // How much mud lies on what is level.

varying vec3 at;
varying vec3 facing;
varying flat float likeness; // 1 for what hangs upside down under the water.

const float LOW_ROUGH = 34.0; // How far off the pictures of bumps are read on Low, in meters.

void vertex() {
	float over = sign(determinant(mat3(MODEL_MATRIX)));
	likeness = over < 0.0 ? 1.0 : 0.0;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (over < 0.0) {
		at.y = 2.0 * base - at.y;
		facing.y = -facing.y;
	}
}

void fragment() {
	float high = at.y - base;
	if (high < -0.015) {
		discard;
	}
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w = sides_that_count(w);
	bvec3 shown = sides_shown(w);
	vec3 p = at / meters;
	vec3 near = three_of(rock_color, p, w, shown);
	vec3 far_ = three(rock_color, p.zxy * 0.23 + 0.37, w.zxy);
	vec3 color = near * mix(vec3(0.6), vec3(1.4), dot(far_, vec3(0.333))) * tint.rgb * bright;
	float level = smoothstep(0.55, 0.85, n.y);
	float patchy = b14_cloud3(at * 0.7) * 0.6 + b14_cloud3(at * 2.9) * 0.4;
	float mud = level * smoothstep(0.75 - roughness * 0.6, 1.0 - roughness * 0.6, patchy + dot(near, vec3(0.3)) * 0.3);
	// Each kind of ground is read only where it shows. The answer is the same for all four pixels that a card
	// shades together, so that it still knows how far away the texture is.
	float turns = fwidth(mud);
	float away = distance(CAMERA_POSITION_WORLD, at);
	float rough = finale_detail > 0.25 ? 1.0 : (1.0 - likeness) * smoothstep(LOW_ROUGH, LOW_ROUGH * 0.6, away);
	float near_by = away - fwidth(away);
	bool bumpy = finale_detail > 0.25 || likeness < 0.5 && near_by < LOW_ROUGH;
	vec3 bend = vec3(0.0);
	if (bumpy && mud - turns < 1.0) {
		bend = three_bump_of(rock_normal, p, w, shown) * (1.0 - mud);
	}
	if (mud + turns > 0.0) {
		if (bumpy) {
			bend += three_bump_of(second_normal, at / second_meters, w, shown) * 1.3 * mud;
		}
		color = mix(color, three_of(second_color, at / second_meters, w, shown) * second_tint.rgb, mud);
	}
	vec3 bent = normalize(n + depth * bend * rough);
	// Moss where water runs, and slime up to where the marsh sometimes stands.
	float fine = finale_detail > 0.25 ? b14_cloud3(at * 11.0) : 0.5; // Too fine to be seen on Low.
	float moss = smoothstep(0.42, 0.85, b14_cloud3(at * vec3(0.5, 0.3, 0.5) + 7.0) * 0.5 + b14_cloud3(at * 3.1) * 0.3 + fine * 0.2 + n.y * 0.12);
	color = mix(color, color * vec3(0.62, 0.78, 0.42) + vec3(0.004, 0.007, 0.002), moss);
	float wet = smoothstep(0.55, 0.05, high + (patchy - 0.5) * 0.3);
	color *= mix(1.0, 0.42, wet);
	float gloss = shine * (0.25 + 0.75 * max(wet, mud * smoothstep(0.45, 0.62, patchy))) * mix(1.0, 0.4, moss);
	vec3 light = finale_light(at, bent, COLOR.r, COLOR.gb * vec2(1.0, mix(0.24, 0.42, smoothstep(12.0, 2.0, high))), 0.12) + b14_flames(at, bent, COLOR.a, 0.1) * COLOR.r;
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 back = reflect(-view, bent);
	float edge = 0.05 + 0.95 * pow(1.0 - clamp(dot(bent, view), 0.0, 1.0), 4.0);
	vec3 glint = vec3(0.0);
	if (finale_detail > 0.25 || likeness < 0.5) {
		glint = finale_key_a_color.rgb * pow(max(dot(back, normalize(finale_key_a.xyz - at)), 0.0), 30.0) * COLOR.g * 0.12 * smoothstep(9.0, 2.0, high)
				+ finale_key_b_color.rgb * pow(max(dot(back, normalize(finale_key_b.xyz - at)), 0.0), 14.0) * COLOR.b * 0.06
				+ FLAME * pow(max(dot(back, normalize(flames[0].xyz - at)), 0.0), 24.0) * COLOR.a * flames[0].w * 6.0 / (distance(flames[0].xyz, at) + 4.0);
	}
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
	vec3 lit = color * light + (glint + b14_air(back) * edge * 1.6) * gloss * COLOR.r;
	EMISSION = b14_veil(lit, CAMERA_POSITION_WORLD, at);
}
