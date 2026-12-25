shader_type spatial;
// Burnished gold or silver over gesso, raised from the page or wrought. It mirrors the sky.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p92_heaven.gdshaderinc"

uniform sampler2D rock_color : source_color, hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(0.95, 0.62, 0.20, 1.0);
uniform vec4 second_tint : source_color = vec4(0.012, 0.03, 0.15, 1.0); // Where the points' alpha is 0.
uniform vec2 seen = vec2(0.0);
uniform float turn_at = -0.2; // How far from the camera a face must look to be seen from behind: 0 for thin things.
uniform vec3 glow : source_color = vec3(0.0);
uniform vec4 lit_at = vec4(0.0); // A place that shines, and how strongly.
uniform float lit_wide = 3.2;
uniform vec4 words[5]; // The same for the five words in the margin.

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
	n *= dot(n, normalize(CAMERA_POSITION_WORLD - place)) < turn_at ? -1.0 : 1.0; // Thin things have two sides.
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	float cloud = three(rock_color, place * 0.31, w).g;
	float fine = three(rock_color, place * 1.9 + 0.4, w).g;
	vec3 bump = three(rock_normal, place * 0.9, w) * 2.0 - 1.0;
	float metal = smoothstep(0.4, 0.6, COLOR.a);
	vec3 bent = normalize(n + vec3(bump.x, bump.y * 0.3, bump.x * bump.y) * 0.20);
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	vec3 to = reflect(-view, bent);
	vec2 reaches = max(COLOR.gb, seen);
	float open = COLOR.r;
	vec3 color = mix(second_tint.rgb * mix(0.6, 1.7, fine), tint.rgb * mix(0.80, 1.1, cloud), metal);
	float bare = smoothstep(0.66, 0.8, fine * 0.55 + (1.0 - cloud) * 0.35 + 0.06) * metal; // Rubbed down to the red clay.
	color = mix(color, color * vec3(0.72, 0.42, 0.34), bare * 0.55 * step(tint.b * 1.6, tint.r));
	vec3 light = finale_light(place, bent, open, reaches, 0.1);
	vec3 mirrored = heaven_soft(to);
	// Metal shows dark and bright: what it mirrors below is the page in shade.
	mirrored = mix(mirrored, vec3(0.055, 0.08, 0.19), smoothstep(0.1, -0.45, to.y) * 0.85);
	mirrored = mix(mirrored, mirrored * mirrored * 1.15, metal);
	float spot = pow(max(dot(bent, normalize(view + finale_key_a.xyz)), 0.0), 48.0) * reaches.x;
	vec3 way_b = normalize(finale_key_b.xyz - place);
	float spot_b = pow(max(dot(bent, normalize(view + way_b)), 0.0), 40.0) * reaches.y;
	float edge = pow(1.0 - clamp(dot(bent, view), 0.0, 1.0), 4.0);
	color = mix(color, color * vec3(0.88, 0.90, 0.58), metal * step(tint.b * 1.6, tint.r)); // Bright gold turns pale on film. This stays deep.
	vec3 lit = color * light * mix(1.0, 0.36, metal);
	lit += mix(vec3(0.12 + edge * 0.5), color * 1.38 + edge * 0.12, metal) * mirrored * mix(open * open, open, 0.4) * (1.0 - bare * 0.5);
	lit += mix(vec3(0.2), mix(color, vec3(1.0, 0.9, 0.7), 0.35), metal) * (finale_key_a_color.rgb * spot * 2.2 + finale_key_b_color.rgb * spot_b * 1.3);
	float close = exp(-pow(abs(distance(place, lit_at.xyz) / lit_wide), 4.0)) * lit_at.w;
	for (int i = 0; i < 5; i++) {
		close += exp(-pow(abs(distance(place, words[i].xyz) / 2.9), 8.0)) * words[i].w;
	}
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = lit + glow * color * open + vec3(1.0, 0.78, 0.4) * metal * close * 1.6;
}
