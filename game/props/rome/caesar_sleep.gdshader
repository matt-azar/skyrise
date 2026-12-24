shader_type canvas_item;
// What the sleeper sees: night, in which only red keeps its color.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float night = 0.0;
uniform float shut = 0.0; // Eyelids.
uniform float clock = 0.0;

void fragment() {
	vec2 at = SCREEN_UV;
	at += night * 0.0022 * vec2(sin(at.y * 11.0 + clock * 0.8), cos(at.x * 9.0 + clock * 0.65));
	vec3 seen = texture(screen, at).rgb;
	float light = dot(seen, vec3(0.3, 0.55, 0.15));
	float red = clamp((seen.r - max(seen.g, seen.b) * 1.35) * 5.0, 0.0, 1.0) * smoothstep(0.02, 0.12, seen.r);
	vec3 dark = pow(light, 1.25) * vec3(0.42, 0.62, 0.9);
	vec3 dreamt = mix(dark, seen * vec3(1.15, 0.6, 0.6), red);
	float edge = smoothstep(0.95, 0.25, length((SCREEN_UV - 0.5) * vec2(1.15, 1.0)));
	vec3 color = mix(seen, dreamt * mix(0.25, 1.0, edge), night);
	float lid = abs(SCREEN_UV.y - 0.5) * 2.0 + 0.12 * pow(abs(SCREEN_UV.x - 0.5) * 2.0, 2.0);
	color *= 1.0 - smoothstep(1.05 - shut * 1.3, 1.35 - shut * 1.3, lid) * step(0.001, shut);
	COLOR = vec4(color, 1.0);
}
