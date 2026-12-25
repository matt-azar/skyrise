shader_type canvas_item;
// A dark, still frame round the view while everything else turns over.

uniform float strength = 0.0;
uniform float ratio = 1.78;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(ratio, 1.0);
	COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.22, 0.56, length(p)) * strength);
}
