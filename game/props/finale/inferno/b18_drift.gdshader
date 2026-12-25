shader_type spatial;
// Snow blown low over the ice, away from Lucifer, in the time of his wings.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform sampler2D frost : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 heart;
uniform float blown = 0.0; // Meters that the wind has gone.
uniform float strength = 1.0;
uniform float seed = 0.0;

varying vec3 at;

void vertex() {
	// The sheet goes along with the eyes.
	VERTEX.xz += CAMERA_POSITION_WORLD.xz - MODEL_MATRIX[3].xz;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = at.xz - heart;
	float r = length(p);
	float around = atan(p.x, p.y);
	vec2 flow = vec2(r - blown * (1.0 + seed * 0.13), around * 34.0 + seed * 7.0 + sin(r * 0.11 + seed) * 1.3);
	float snake = texture(frost, flow / vec2(27.0, 8.0)).b;
	float fine = texture(frost, flow / vec2(11.0, 2.6) + 0.3).b;
	float grain = texture(frost, flow / vec2(4.0, 1.2)).r;
	float thick = smoothstep(0.56, 0.9, snake) * smoothstep(0.35, 0.8, fine) * (0.55 + 0.75 * grain);
	float far = distance(CAMERA_POSITION_WORLD, at);
	thick *= smoothstep(1.2, 4.0, far) * smoothstep(75.0, 35.0, far) * smoothstep(9.0, 16.0, r) * smoothstep(100.0, 84.0, r);
	thick *= smoothstep(0.7, 0.25, normalize(CAMERA_POSITION_WORLD - at).y);
	vec3 light = finale_sky.rgb * 1.6 + finale_key(finale_key_b, finale_key_b_color.rgb, at, vec3(0, 1, 0), 0.4) + finale_key(finale_key_a, finale_key_a_color.rgb, at, vec3(0, 1, 0), 0.4) * 0.6;
	ALBEDO = vec3(0.75, 0.86, 0.96) * light;
	ALPHA = clamp(thick * strength, 0.0, 0.5);
}
