shader_type spatial;
// The air: what is far off trembles over the fires, and the smoke between glows where they burn.
// It is drawn before the flames, over the whole view. Low has b15_haze_low instead.
render_mode unshaded, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled, cull_disabled;
#include "b15_smoke.gdshaderinc"

uniform sampler2D scene : hint_screen_texture, filter_linear;
uniform float tremble = 0.0035;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	vec3 there = seen_at(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	vec3 way = there - CAMERA_POSITION_WORLD;
	float far = min(length(way), 90.0);
	way = normalize(way);
	float low = there.y - origin.y;
	float shakes = smoothstep(7.0, 32.0, far) * smoothstep(13.0, 1.0, low) * smoothstep(-1.5, 0.0, CAMERA_POSITION_WORLD.y - origin.y) * fires;
	vec2 uv = SCREEN_UV;
	if (shakes > 0.0) {
		vec3 q = vec3(SCREEN_UV.x * 9.0 * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, SCREEN_UV.y * 6.0 + TIME * 0.75, TIME * 0.12);
		uv += (texture(lumps, q).rg - 0.5) * tremble * shakes;
		if (length(seen_at(uv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX) - CAMERA_POSITION_WORLD) < 6.0) {
			uv = SCREEN_UV; // Nothing near may be smeared.
		}
	}
	vec3 behind = texture(scene, uv).rgb;
	float start = fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584))));
	vec4 smoke = b15_smoke(CAMERA_POSITION_WORLD, way, far, start, int(mix(6.0, 12.0, finale_detail)));
	ALBEDO = behind * smoke.w + smoke.rgb;
	ALPHA = 1.0;
}
