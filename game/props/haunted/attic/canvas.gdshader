shader_type spatial;
// A picture gone over in studio grays, on canvas that has been rolled too often.
render_mode cull_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform float shown = 1.0; // How far down it is, from 0 to 1.

void fragment() {
	vec2 at = vec2(UV.x, UV.y * shown + (1.0 - shown));
	float gray = dot(texture(picture, clamp(at, vec2(0.03), vec2(0.97))).rgb, vec3(0.3, 0.55, 0.15));
	gray = 0.10 + 0.62 * pow(gray, 0.85);
	float fold = smoothstep(0.012, 0.0, abs(fract(at.y * 5.0 + 0.07 * sin(at.x * 5.0)) - 0.5)) * 0.10;
	float weave = 0.5 + 0.25 * sin(at.x * 1500.0) + 0.25 * sin(at.y * 1300.0);
	float edge = smoothstep(0.0, 0.03, min(at.x, 1.0 - at.x));
	vec3 paint = mix(vec3(0.2, 0.16, 0.12), vec3(0.93, 0.84, 0.7), gray) * (1.0 - fold) * (0.94 + 0.06 * weave);
	ALBEDO = mix(vec3(0.42, 0.37, 0.29), paint, edge);
	ROUGHNESS = 0.95;
}
