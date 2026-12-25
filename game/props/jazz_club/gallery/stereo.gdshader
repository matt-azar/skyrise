shader_type canvas_item;
// One card seen through a stereoscope: its left and right views, blended as the head moves.

uniform vec2 card = vec2(0.0); // Which card, in steps of a half and a quarter of the sheet.
uniform float eye : hint_range(0.0, 1.0) = 0.5; // 0 is the left view.
uniform vec2 slide = vec2(0.0);

void fragment() {
	vec2 at = (UV - 0.5) * vec2(1.7778, 1.0);
	vec2 from = at / 0.86 + 0.5 + slide;
	from.x += (eye - 0.5) * 0.018;
	vec3 seen = vec3(0.02);
	if (from.x > 0.0 && from.x < 1.0 && from.y > 0.0 && from.y < 1.0) {
		vec2 left = (card + vec2(from.x * 0.5, from.y)) * vec2(0.5, 0.25);
		seen = mix(texture(TEXTURE, left).rgb, texture(TEXTURE, left + vec2(0.25, 0.0)).rgb, smoothstep(0.35, 0.65, eye));
	}
	float out_by = length(at * vec2(0.92, 1.0));
	seen *= mix(1.0, 0.5, smoothstep(0.2, 0.46, out_by));
	float edge = smoothstep(0.475, 0.45, out_by);
	float rim = smoothstep(0.455, 0.465, out_by) * smoothstep(0.49, 0.475, out_by);
	COLOR = vec4(mix(vec3(0.03, 0.022, 0.018), seen, edge) + rim * vec3(0.2, 0.12, 0.06), 1.0);
}
