shader_type spatial;
// Blood from the broken twig: a thread that runs down the bark, or drops that fall. It always faces the player.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "b16_fire.gdshaderinc"

uniform float much = 0.0;
uniform float drops = 0.0;

void vertex() {
	vec3 to = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 side = normalize(vec3(to.z, 0.0, -to.x));
	vec3 at = MODEL_MATRIX[3].xyz + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0) + normalize(to) * 0.09;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	float x = UV.x - 0.5;
	float shape;
	if (drops > 0.5) {
		float t = TIME * 0.9;
		shape = 0.0;
		for (int i = 0; i < 3; i++) {
			float life = fract(t + float(i) * 0.37);
			float y = life * life;
			vec2 d = vec2(x * 0.06, (UV.y - y) * 1.5);
			shape += smoothstep(0.013, 0.007, length(d * vec2(1.0, 0.45)));
		}
		shape *= step(0.15, much) * much;
	} else {
		float run = much * 1.15;
		float wander = (f_cloud(vec2(UV.y * 7.0, 1.0)) - 0.5) * 0.45;
		float wide = 0.10 + 0.09 * f_cloud(vec2(UV.y * 5.0 - TIME * 0.3, 4.0)) + 0.10 * smoothstep(0.08, 0.0, abs(UV.y - run + 0.06));
		shape = smoothstep(wide, wide * 0.6, abs(x - wander)) * step(UV.y, run);
	}
	float gloss = smoothstep(0.10, 0.0, abs(x + 0.05));
	ALBEDO = vec3(0.20, 0.006, 0.004) + vec3(0.55, 0.16, 0.10) * gloss * 0.5;
	ALPHA = clamp(shape, 0.0, 1.0);
}
