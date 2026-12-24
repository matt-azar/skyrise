shader_type spatial;
// A flame about 0.036 m tall that leans and stretches, each in its own time.
// `strength` is 1 when it burns well and near 0 when it is about to go out.
render_mode unshaded, shadows_disabled;

uniform vec3 low : source_color = vec3(1.0, 0.45, 0.12);
uniform vec3 high_color : source_color = vec3(1.0, 0.82, 0.48);
instance uniform float strength = 1.0;
varying float high;

void vertex() {
	float own = dot(NODE_POSITION_WORLD, vec3(7.1, 3.3, 5.7));
	high = VERTEX.y / 0.036;
	float lean = sin(TIME * 2.3 + own) * 0.6 + sin(TIME * 5.9 + own * 2.0) * 0.4;
	VERTEX.x += lean * mix(0.011, 0.0035, strength) * high * high;
	VERTEX.y *= (1.0 + 0.12 * sin(TIME * 7.7 + own) * high) * mix(0.3, 1.0, strength);
	VERTEX.xz *= mix(0.75, 1.0, min(strength, 1.0));
}

void fragment() {
	float heart = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 color = mix(low, high_color, smoothstep(0.1, 0.55, high) * mix(0.55, 1.0, heart));
	color = mix(vec3(0.08, 0.16, 0.6), color, smoothstep(0.0, 0.16, high)); // Blue at the root.
	ALBEDO = color * mix(1.0, 2.6, smoothstep(0.0, 0.5, high)) * mix(0.5, 1.0, strength);
}
