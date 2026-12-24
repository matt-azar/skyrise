shader_type spatial;
render_mode unshaded;
// The picture from the other side of old glass, with fog and writing on it.
uniform sampler2D view : source_color, filter_linear;
uniform sampler2D wiped : filter_linear, repeat_disable;
uniform sampler2D word : filter_linear, repeat_disable, hint_default_black;
uniform float fog = 0.0;
uniform float written = 0.0;
uniform float bright = 1.3;

float spots(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 at = vec2(1.0 - UV.x, UV.y);
	vec2 page = vec2(UV.x, (UV.y - 0.5) * 1.3 + 0.5);
	// Written from top to bottom, left to right.
	float reached = smoothstep(0.0, 0.03, written * 1.4 - (floor(page.y * 3.2) + page.x) / 3.2);
	float clear = max(texture(wiped, UV).r, texture(word, page).r * reached * 0.9);
	float mist = fog * (1.0 - clear) * smoothstep(-0.25, 0.75, UV.y + fog * 0.7);
	vec3 seen = texture(view, at).rgb;
	if (mist > 0.01) {
		vec3 soft = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785;
			soft += texture(view, at + vec2(cos(a), sin(a)) * 0.045 * mist).rgb;
		}
		seen = mix(seen, soft / 8.0 * 0.45 + vec3(0.17, 0.165, 0.155), mist * 0.9);
	}
	// The silver has gone at the edges.
	vec2 edge = min(UV, 1.0 - UV);
	float worn = smoothstep(0.1, 0.0, min(edge.x, edge.y) + 0.05 * spots(UV * 40.0) - 0.02);
	ALBEDO = mix(seen * bright * vec3(0.93, 0.98, 0.94), vec3(0.03, 0.026, 0.02), worn * 0.8);
}
