shader_type spatial;
render_mode cull_disabled;
// One long feather for each strip: UV.x across, UV.y from the quill to the tip.
uniform vec3 color : source_color = vec3(0.9, 0.5, 0.3);
uniform vec3 tip : source_color = vec3(1.0, 0.85, 0.6);
uniform float eye = 0.0; // 1 gives peacock eyes.
uniform float glow = 0.12;

void fragment() {
	float side = UV.x * 2.0 - 1.0;
	float s = UV.y;
	float wide = pow(sin(3.1416 * pow(s, 1.7) * 0.93 + 0.1), 0.6);
	float barb = s * 26.0 - abs(side) * 3.0;
	float split = step(0.86, fract(sin(floor(barb) * 12.99 + sign(side)) * 43758.5));
	if (abs(side) > max(wide, 0.05) * (1.0 - split * 0.45)) {
		discard;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 paint = mix(color, tip, smoothstep(0.45, 1.0, s));
	paint *= 0.82 + 0.18 * sin(barb * 6.283);
	float spot = length(vec2(side * 0.9, (s - 0.8) * 5.0));
	paint = mix(paint, vec3(0.9, 0.62, 0.18), eye * (1.0 - smoothstep(0.62, 0.7, spot)));
	paint = mix(paint, vec3(0.04, 0.08, 0.35), eye * (1.0 - smoothstep(0.36, 0.42, spot)));
	paint = mix(paint, vec3(0.95, 0.92, 0.8), (1.0 - smoothstep(0.03, 0.07, abs(side))) * (1.0 - s) * 0.8);
	ALBEDO = paint;
	EMISSION = paint * glow;
	ROUGHNESS = 0.85;
}
