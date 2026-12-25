shader_type spatial;
// A glass over a printed leaf: the same picture, larger, and bent toward the rim.
render_mode unshaded;

uniform sampler2D print : source_color, filter_linear_mipmap;
uniform vec2 at = vec2(0.5);
uniform vec2 lens = vec2(0.1); // Its radius, for a leaf one wide and one high
uniform float zoom = 4.0;
uniform float empty = 0.0; // Over nothing: only the lining of the case

void fragment() {
	vec2 way = UV * 2.0 - 1.0;
	float r = length(way);
	if (r > 1.0) discard;
	vec3 seen = texture(print, at + way * lens / zoom * (1.0 + 0.25 * r * r)).rgb;
	seen = mix(seen, vec3(0.045, 0.07, 0.13), empty);
	ALBEDO = mix(seen, vec3(0.05, 0.04, 0.03), smoothstep(0.88, 1.0, r)) + vec3(0.12) * smoothstep(0.25, 0.0, length(way - vec2(-0.45, -0.5)));
}
