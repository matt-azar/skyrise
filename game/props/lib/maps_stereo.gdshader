shader_type canvas_item;
// A stereograph seen from a point between and a little beyond its two halves. `near`
// tells how far each part of the left picture has moved in the right one.

uniform sampler2D pair : source_color, filter_linear_mipmap;
uniform sampler2D near : filter_linear;
uniform int way = 0; // 0 in the round, 1 side by side, 2 crossed.
uniform float eye = 0.5; // 0 at the left picture, 1 at the right.
uniform float focus = 0.0;
uniform float fade = 1.0;

float moved(vec2 at) {
	return (texture(near, clamp(at, 0.002, 0.998)).r * 255.0 / 8.0 - 16.0) / 320.0;
}

vec3 half_of(vec2 at, float right) {
	return textureLod(pair, vec2((clamp(at.x, 0.002, 0.998) + right) * 0.5, at.y), 0.0).rgb;
}

void fragment() {
	vec3 color;
	if (way == 0) {
		vec2 at = UV;
		at.x = 0.04 + at.x * 0.92;
		float x = at.x;
		for (int i = 0; i < 5; i++) {
			x = at.x + eye * (moved(vec2(x, at.y)) - focus);
		}
		float d = moved(vec2(x, at.y));
		color = mix(half_of(vec2(x, at.y), 0.0), half_of(vec2(x - d, at.y), 1.0), smoothstep(0.1, 0.9, eye));
	} else {
		float right = step(0.5, UV.x);
		vec2 at = vec2(fract(UV.x * 2.0), UV.y);
		color = half_of(at, way == 2 ? 1.0 - right : right);
		color *= smoothstep(0.0, 0.004, abs(UV.x - 0.5));
	}
	vec2 rim = abs(UV - 0.5) * 2.0;
	float shade = way == 0 ? 1.0 - 0.55 * smoothstep(0.75, 1.12, length(rim * vec2(0.86, 0.8))) : 1.0;
	COLOR = vec4(color * shade * fade, 1.0);
}
