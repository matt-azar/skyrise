shader_type canvas_item;
// One camera's picture, large. Turn and zoom are worked out from a wide still,
// or `live` shows a picture that already looks the right way.

#include "lens.gdshaderinc"

uniform vec2 turn = vec2(0.0);
uniform float tall = 0.45;
uniform bool live = false;
uniform float trouble = 0.0;
uniform float color_amount : hint_range(0.0, 1.0) = 0.8;

void fragment() {
	float beat = floor(TIME * 12.0);
	vec2 uv = UV;
	uv.x += (hash(vec2(floor(uv.y * 70.0), beat)) - 0.5) * 0.12 * trouble;
	vec2 at = live ? uv : lens(uv, turn, tall);
	vec3 seen = texture(TEXTURE, at).rgb;
	if (!live && (at.x < 0.0 || at.x > 1.0 || at.y < 0.0 || at.y > 1.0)) {
		seen = vec3(0.0);
	}
	float grey = dot(seen, vec3(0.3, 0.59, 0.11));
	seen = mix(vec3(grey) * vec3(0.86, 1.02, 0.96), seen, color_amount) * 1.1;
	seen += (hash(floor(UV * vec2(420.0, 262.0)) + beat) - 0.5) * (0.045 + trouble * 0.6);
	seen *= 0.95 + 0.05 * sin(UV.y * 262.0 * 3.14159);
	vec2 edge = UV - 0.5;
	COLOR = vec4(seen * (1.0 - dot(edge, edge) * 0.7), 1.0);
}
