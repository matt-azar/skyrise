shader_type spatial;
// The magic lantern's screen. One slide fades into the next, on cloth that is a little uneven.

uniform sampler2D now : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D next : source_color, filter_linear_mipmap, repeat_disable;
uniform float now_shape = 1.0; // Width over height.
uniform float next_shape = 1.0;
uniform float turn = 0.0; // 0 shows `now`, 1 shows `next`.
uniform float lamp = 0.0;
uniform float clock = 0.0;

vec3 slide(sampler2D picture, float shape, vec2 at, vec2 slip) {
	vec2 size = shape > 1.0 ? vec2(0.94, 0.94 / shape) : vec2(0.94 * shape, 0.94);
	vec2 uv = (at - 0.5 + slip) / size + 0.5;
	vec2 inside = smoothstep(vec2(0.0), vec2(0.006), uv) * smoothstep(vec2(0.0), vec2(0.006), 1.0 - uv);
	return texture(picture, clamp(uv, 0.0, 1.0)).rgb * inside.x * inside.y;
}

void fragment() {
	float weave = 0.97 + 0.03 * sin(UV.x * 620.0) * sin(UV.y * 620.0);
	vec3 light = slide(now, now_shape, UV, vec2(turn * 0.02, 0.0)) * (1.0 - turn) + slide(next, next_shape, UV, vec2((turn - 1.0) * 0.02, 0.0)) * turn;
	float edge = 1.0 - 0.35 * smoothstep(0.3, 0.75, distance(UV, vec2(0.5)));
	float flicker = 0.97 + 0.03 * sin(clock * 9.0) * sin(clock * 5.3);
	ALBEDO = vec3(0.78, 0.73, 0.62) * weave * (1.0 - 0.75 * lamp);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = light * vec3(1.0, 0.93, 0.8) * edge * flicker * lamp * weave * 0.95;
}
