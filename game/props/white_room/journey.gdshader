shader_type canvas_item;
// What is seen on the way through the slab: light from two planes that meet far
// ahead, then white.

#include "res://game/props/white_room/light_streaks.gdshaderinc"

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float shape = 1.78; // Width over height.

void fragment() {
	vec2 at = (UV - 0.5) * vec2(shape, 1.0);
	float tilt = progress * progress * 1.2;
	at = mat2(vec2(cos(tilt), sin(tilt)), vec2(-sin(tilt), cos(tilt))) * at;
	float near = max(abs(at.x), 0.004);
	float depth = 0.55 / near;
	float across = at.y / near * 0.55 + (at.x < 0.0 ? 0.0 : 31.0);
	float time = TIME * 1.4 + progress * progress * 14.0;
	vec3 light = streaks(across, depth, time) * min(depth * 0.32, 2.6);
	float gap = exp(-near * 26.0);
	light += vec3(0.9, 0.95, 1.0) * gap * (0.25 + progress);
	light = light / (light + 0.7) * 1.35;
	light = mix(light, vec3(0.96, 0.98, 1.0), smoothstep(0.78, 1.0, progress));
	COLOR = vec4(light, smoothstep(0.0, 0.07, progress));
}
