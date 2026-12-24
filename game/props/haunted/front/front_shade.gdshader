shader_type spatial;
render_mode unshaded, blend_mix, cull_back, shadows_disabled;
// A lit window blind, seen from the yard, and somebody's shadow on it.
instance uniform float glow = 0.0;
instance uniform float walk = -1.0; // Where the shadow stands: -1 to 1 across the window.
instance uniform float turned = 0.0; // 1 when it faces the glass.
instance uniform float who = 0.0; // 0 a woman, 1 a man, 2 a child.

float ellipse(vec2 p, vec2 at, vec2 r) {
	return length((p - at) / r) - 1.0;
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y); // y up from the sill, in window heights.
	p.x *= 0.55;
	float tall = who > 1.5 ? 0.56 : 0.86;
	vec2 q = vec2(p.x - walk * 0.5, p.y) / tall;
	float lean = mix(0.016, 0.0, turned);
	float body = ellipse(q, vec2(0.0, 0.915), vec2(0.052, 0.07));
	body = min(body, ellipse(q, vec2(0.05 * (1.0 - turned), 0.9), vec2(0.02, 0.012))); // A nose, from the side.
	if (who != 1.0) {
		body = min(body, ellipse(q, vec2(-0.045 * (1.0 - turned), 0.945 + 0.03 * turned), vec2(0.036, 0.036)));
	}
	body = min(body, abs(q.x) / 0.024 + max(0.0, abs(q.y - 0.83) - 0.05) * 60.0 - 1.0);
	float shoulder = mix(0.085, 0.135, turned) * (who == 1.0 ? 1.15 : 1.0);
	float waist = who == 1.0 ? shoulder * 0.85 : shoulder * 0.62;
	float half_width = q.y > 0.55 ? mix(waist, shoulder, smoothstep(0.55, 0.74, q.y)) * (1.0 - smoothstep(0.76, 0.815, q.y) * 0.8)
			: mix(who == 1.0 ? shoulder * 0.8 : 0.24, waist, smoothstep(0.0, 0.55, q.y));
	if (q.y < 0.815) {
		body = min(body, abs(q.x + lean) / half_width - 1.0);
	}
	float soft = fwidth(body) * 1.5 + 0.12;
	float shadow = 1.0 - smoothstep(-soft, soft, body);
	float hem = smoothstep(0.03, 0.036, UV.x) * smoothstep(0.97, 0.964, UV.x) * smoothstep(0.985, 0.975, UV.y);
	float cloth = 0.82 + 0.18 * smoothstep(0.75, 0.0, length(p - vec2(0.0, 0.62)));
	vec3 light = vec3(1.0, 0.66, 0.32) * cloth * (0.93 + 0.07 * sin(UV.x * 220.0) * sin(UV.y * 300.0));
	ALBEDO = mix(light, vec3(0.1, 0.045, 0.02), shadow * 0.9) * hem * 0.9;
	ALPHA = glow * 0.96;
}
