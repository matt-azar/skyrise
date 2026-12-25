shader_type spatial;
// Words cut into the cornice and gilded. The gold has gone from some of them.
render_mode depth_draw_never, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p83_light.gdshaderinc"

uniform sampler2D words : repeat_disable, filter_linear_mipmap_anisotropic; // White on black.
uniform vec2 size = vec2(1.0);
uniform vec3 gold : source_color = vec3(0.86, 0.60, 0.22);
uniform float lit = 0.0; // They light up as the player passes.
uniform vec2 seen = vec2(1.0);

varying vec3 at;
varying vec3 out_;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_ = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float ink(vec2 uv) {
	return texture(words, uv).r;
}

void fragment() {
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), out_) + vec3(1e-12));
	vec2 slope = vec2(0.0);
	for (int i = 0; i < 6; i++) {
		float angle = float(i) * 1.0472;
		vec2 way = vec2(cos(angle), sin(angle));
		slope += way * ink(UV + vec2(way.x, -way.y) * 0.009 / size);
	}
	vec3 normal = normalize(out_ + (side * slope.x + vec3(0.0, 1.0, 0.0) * slope.y) * 0.55);
	vec2 shown = vec2(seen.x * p83_bars(at), seen.y);
	vec3 light = finale_light(at, normal, 0.85, shown, 0.15);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float glint = pow(max(dot(normal, normalize(view + finale_key_a.xyz)), 0.0), 14.0) * shown.x;
	float moon = pow(max(dot(normal, normalize(view + finale_key_b.xyz)), 0.0), 10.0) * shown.y;
	ALBEDO = gold;
	METALLIC = 0.7;
	ROUGHNESS = 0.35;
	EMISSION = gold * (light * 0.75 + finale_key_a_color.rgb * glint * 1.4 + finale_key_b_color.rgb * moon * 1.6 + lit * 1.3) * 0.9;
	ALPHA = smoothstep(0.32, 0.62, ink(UV));
}
