shader_type spatial;
// Roll paper moving past the reading bar, with the holes of data/music in it.

uniform sampler2D holes : filter_nearest, repeat_disable;
uniform float now = 0.0; // Seconds played.
uniform float seconds = 1.0; // Length of the holes picture.
uniform float shown = 5.0; // Seconds of paper in the window.

void fragment() {
	vec2 at = UV;
	// The bar sits a third of the way up. Paper runs down past it.
	float when = now + (0.66 - at.y) * shown;
	float across = (at.x - 0.05) / 0.9;
	float hole = 0.0;
	if (across > 0.0 && across < 1.0 && when > 0.0 && when < seconds) {
		float slot = abs(fract(across * 88.0) - 0.5);
		hole = texture(holes, vec2(across, when / seconds)).r * step(slot, 0.34);
	}
	vec3 paper = vec3(0.78, 0.69, 0.5) * (0.96 + 0.04 * sin(when * 9.0 + at.x * 3.0));
	paper *= 1.0 - 0.25 * smoothstep(0.03, 0.0, min(at.x, 1.0 - at.x));
	float bar = smoothstep(0.022, 0.018, abs(at.y - 0.66));
	vec3 color = mix(paper, vec3(0.05, 0.035, 0.025), hole);
	color = mix(color, mix(vec3(0.42, 0.28, 0.1), vec3(0.03), hole), bar * 0.8);
	ALBEDO = color;
	ROUGHNESS = 0.85;
}
