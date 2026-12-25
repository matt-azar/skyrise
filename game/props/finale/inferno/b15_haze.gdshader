shader_type spatial;
// The air: what is far off trembles over the fires, and the smoke between glows where they burn.
// It is drawn before the flames, over the whole view.
render_mode unshaded, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled, cull_disabled;
#include "b15_fire.gdshaderinc"

uniform sampler2D depth_picture : hint_depth_texture, filter_nearest;
uniform sampler2D scene : hint_screen_texture, filter_linear;
uniform sampler3D lumps : repeat_enable, filter_linear;
uniform float tremble = 0.0035;
uniform float thick = 0.015;
uniform vec3 far_color : source_color = vec3(0.07, 0.012, 0.005);

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

vec3 seen_at(vec2 uv, mat4 unproject, mat4 view) {
	vec4 p = unproject * vec4(uv * 2.0 - 1.0, texture(depth_picture, uv).r, 1.0);
	return (view * vec4(p.xyz / p.w, 1.0)).xyz;
}

void fragment() {
	vec3 there = seen_at(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	vec3 way = there - CAMERA_POSITION_WORLD;
	float far = min(length(way), 90.0);
	way = normalize(way);
	float low = there.y - origin.y;
	float shakes = smoothstep(7.0, 32.0, far) * smoothstep(13.0, 1.0, low) * smoothstep(-1.5, 0.0, CAMERA_POSITION_WORLD.y - origin.y) * fires * min(finale_detail * 4.0, 1.0); // Not on Low.
	vec2 uv = SCREEN_UV;
	if (shakes > 0.0) {
		vec3 q = vec3(SCREEN_UV.x * 9.0 * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, SCREEN_UV.y * 6.0 + TIME * 0.75, TIME * 0.12);
		uv += (texture(lumps, q).rg - 0.5) * tremble * shakes;
		if (length(seen_at(uv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX) - CAMERA_POSITION_WORLD) < 6.0) {
			uv = SCREEN_UV; // Nothing near may be smeared.
		}
	}
	vec3 behind = texture(scene, uv).rgb;
	vec3 lit = vec3(0.0);
	float start = fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584))));
	float before = 0.0;
	float clear = 1.0;
	int steps = int(mix(6.0, 12.0, finale_detail));
	for (int i = 0; i < steps; i++) {
		float t = (float(i) + start) / float(steps);
		float went = far * t * t;
		vec3 p = CAMERA_POSITION_WORLD + way * went;
		float high = p.y - origin.y;
		float dense = thick * (0.25 + 1.0 * exp(-max(high, 0.0) * 0.16)) * smoothstep(-3.0, -0.5, high);
		dense *= 0.55 + 0.9 * texture(lumps, p * vec3(0.045, 0.07, 0.045) + vec3(0.0, -TIME * 0.02, 0.0)).g;
		float soak = 1.0 - exp(-dense * (went - before));
		before = went;
		float amount = textureLod(glow, (p.xz - origin.xz - vec2(0.0, GLOW_MIDDLE)) / GLOW_SPAN + 0.5, 3.0 + 0.12 * max(high, 0.0)).r;
		amount = amount * amount * 2.5 / (1.0 + max(high, 0.0) * 0.10);
		lit += clear * soak * (far_color * 0.6 + vec3(1.0, 0.13, 0.025) * amount * 0.6) * fires;
		clear *= 1.0 - soak;
	}
	ALBEDO = behind * clear + lit;
	ALPHA = 1.0;
}
