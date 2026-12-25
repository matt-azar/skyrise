shader_type spatial;
// Rain farther off, as sheets that hang across the cavern and sway. Each is one flat curtain.
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
#include "b12_wet.gdshaderinc"

uniform float seed = 0.0;
uniform float strength = 1.0;
uniform vec3 color : source_color = vec3(0.3, 0.23, 0.15);

varying vec3 at;

float streaks(vec2 p, float wide, float time) {
	float column = floor(p.x / wide);
	float r = b12_grain(vec2(column, seed));
	float long_ = wide * (26.0 + 30.0 * r);
	float y = p.y / long_ + time * (9.0 + 3.0 * r) / long_ + r * 13.0;
	float drop = b12_grain(vec2(column + 0.5, floor(y) + seed * 3.0));
	float f = fract(y);
	return smoothstep(0.45, 0.9, drop) * (1.0 - abs(fract(p.x / wide) * 2.0 - 1.0)) * smoothstep(0.0, 0.2, f) * smoothstep(1.0, 0.35, f);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD;
	float far = length(to);
	vec2 p = vec2(at.x - at.y * 0.10, at.y);
	// Threads always a few dots wide, however far off the sheet is.
	float size = log2(max(fwidth(p.x) * 3.2, 0.004));
	float wide = exp2(floor(size));
	float thread = mix(streaks(p, wide, TIME), streaks(p + 3.3, wide * 2.0, TIME), fract(size));
	// Folds of heavier rain that wander along it.
	float fold = b12_cloud(vec2(p.x * 0.22 + TIME * 0.12 + seed * 9.0, p.y * 0.05 + TIME * 0.25));
	fold = smoothstep(0.25, 0.85, fold * 0.7 + b12_cloud(vec2(p.x * 0.75 - TIME * 0.2, seed * 5.0 + TIME * 0.1)) * 0.3);
	float toward = max(dot(to / far, normalize(finale_key_a.xyz - vec3(0.0, 2.0, 0.0) - CAMERA_POSITION_WORLD)), 0.0);
	float lit = 0.25 + 2.6 * pow(abs(toward), 9.0);
	float ends = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x) * smoothstep(1.0, 0.8, UV.y);
	float near = smoothstep(4.0, 9.0, abs(to.z));
	ALBEDO = (color * 0.5 + finale_key_a_color.rgb * 0.05 * color / 0.3) * lit * (0.6 + 0.9 * thread);
	ALPHA = clamp((0.05 + 0.10 * fold) * (0.45 + thread * (1.2 + fold * 2.2)), 0.0, 0.7) * ends * near * strength;
}
