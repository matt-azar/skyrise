shader_type canvas_item;
// The round view down an eyepiece: colors part at the rim, and the edge is soft.
render_mode unshaded;

uniform float open = 1.0; // 0 is an eye not yet at the glass.
uniform vec2 slip = vec2(0.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0 - slip * (1.0 - open);
	float r = length(p);
	float spread = 0.006 * r * r;
	vec2 at = UV - 0.5;
	vec3 color = vec3(texture(TEXTURE, at * (1.0 - spread) + 0.5).r, texture(TEXTURE, UV).g, texture(TEXTURE, at * (1.0 + spread) + 0.5).b);
	float rim = 0.97 * open;
	color *= smoothstep(rim, rim - 0.05, r);
	color *= 1.0 - 0.3 * smoothstep(0.5, 1.0, r);
	// A pointer in the eyepiece, as teachers' microscopes have.
	float needle = smoothstep(0.006, 0.002, abs(p.y + 0.0)) * step(0.32, p.x) * step(p.x, rim);
	color *= 1.0 - 0.75 * needle;
	COLOR = vec4(color, 1.0);
}
