shader_type spatial;
// The light of the next heaven in the doorway: thin circles that widen as they come nearer.
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.85, 0.7);
uniform float strength = 1.0;

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.42)) * vec2(1.5, 2.4);
	float r = length(p);
	float t = fract(log(max(r + 0.02, 1e-6)) * 1.6 - TIME * 0.06);
	float px = fwidth(log(max(r + 0.02, 1e-6)) * 1.6);
	float circle = smoothstep(0.05 + px, 0.05, abs(t - 0.5));
	vec3 near = color * mix(1.7, 0.32, smoothstep(0.0, 1.1, r));
	ALBEDO = (near + color * circle * 0.3) * strength;
}
