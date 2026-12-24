shader_type spatial;
// The oil painting in the entry. `idea` is what it passes for, `oil` is what it is, and
// `wiped` is where the smoke has been rubbed off. The lamp does the rest.

uniform sampler2D oil : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D idea : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D idea_before : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D soot : filter_linear_mipmap;
uniform sampler2D strokes : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D wiped : filter_linear, repeat_disable;
uniform float turning = 1.0; // From idea_before to idea
uniform float guessing = 0.0; // How much of an idea there is at all
uniform float known = 0.0; // How much of the whale
uniform float dawn = 0.0; // Light from the little window

void fragment() {
	vec4 grime = texture(soot, UV);
	float rubbed = texture(wiped, UV).r;
	vec3 truth = texture(oil, UV).rgb;
	vec3 guess = mix(texture(idea_before, UV).rgb, texture(idea, UV).rgb, smoothstep(0.0, 1.0, turning + (grime.r - 0.5) * 0.7 * turning * (1.0 - turning) * 4.0));
	guess *= 0.62 / (1.0 + 1.6 * dot(guess, vec3(0.33))); // Snow and ice are old varnish too.
	// Without an idea it is only shades and shadows, the big dark shape among them.
	float shade = dot(truth, vec3(0.33));
	vec3 chaos = vec3(0.6, 0.47, 0.3) * (0.03 + shade * 0.55 + (grime.r - 0.5) * 0.10);
	vec3 seen = mix(chaos, guess, guessing);
	float becoming = smoothstep(0.0, 1.0, known * 1.9 - (1.0 - shade * 2.2) * 0.9 * (1.0 - known));
	seen = mix(seen, truth * 1.12, becoming);
	float murk = clamp((0.62 + 0.55 * grime.r) * (1.0 - 0.93 * rubbed), 0.0, 1.0) * (1.0 - 0.35 * dawn) * (1.0 - 0.6 * known);
	vec3 varnish = mix(vec3(1.0, 0.84, 0.58), vec3(1.0, 0.95, 0.84), max(rubbed * 0.7, known));
	seen *= varnish * (1.0 - 0.35 * grime.g * (1.0 - 0.4 * known)) * (1.0 - 0.5 * grime.b * (1.0 - rubbed));
	seen = mix(seen, vec3(0.020, 0.014, 0.009), murk * 0.93);
	ALBEDO = seen;
	EMISSION = seen * vec3(0.75, 0.9, 1.1) * dawn * 0.22 + seen * 0.10 * known;
	ROUGHNESS = mix(0.42, 0.85, murk);
	SPECULAR = 0.35;
	NORMAL_MAP = texture(strokes, UV).rgb;
	NORMAL_MAP_DEPTH = mix(0.9, 0.35, murk);
}
