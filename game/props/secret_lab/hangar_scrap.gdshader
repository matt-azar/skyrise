shader_type spatial;
render_mode cull_disabled;
// The scrap on the bench. `state` holds, for each spot: r how much is left, g heat,
// b scorching and a its height.

uniform sampler2D state : filter_linear, repeat_disable;
uniform float deep = 0.14; // Meters between the lowest and highest bend
uniform vec2 size = vec2(0.56, 0.35);
uniform float cooling = 1.0;
uniform float mended = 0.0; // A last glow along what has closed

varying vec3 at;

float height(vec2 uv) {
	return (textureLod(state, uv, 0.0).a - 0.5) * deep;
}

void vertex() {
	vec2 e = vec2(1.0 / 64.0, 1.0 / 40.0);
	float h = height(UV);
	float x = (height(UV + vec2(e.x, 0.0)) - height(UV - vec2(e.x, 0.0))) / (2.0 * e.x * size.x);
	float z = (height(UV + vec2(0.0, e.y)) - height(UV - vec2(0.0, e.y))) / (2.0 * e.y * size.y);
	VERTEX.y += h;
	NORMAL = normalize(vec3(-x, 1.0, -z));
	at = VERTEX;
}

void fragment() {
	vec4 here = texture(state, UV);
	if (here.r < 0.5) {
		discard;
	}
	float grain = fract(sin(dot(floor(UV * vec2(3.0, 420.0)), vec2(12.9, 78.2))) * 43758.5);
	vec3 metal = mix(vec3(0.8, 0.8, 0.84), vec3(0.72, 0.72, 0.77), grain);
	float rim = smoothstep(0.85, 0.5, here.r); // Fresh edges
	ALBEDO = mix(mix(metal, vec3(0.09, 0.08, 0.08), here.b * 0.85), vec3(0.9), rim * 0.4);
	METALLIC = mix(0.55, 0.1, here.b);
	ROUGHNESS = mix(0.24, 0.7, here.b);
	float heat = here.g * cooling;
	EMISSION = vec3(1.0, 0.32, 0.05) * heat * heat * 4.0 + vec3(1.0, 0.8, 0.5) * smoothstep(0.8, 1.0, heat) * 2.0 + vec3(0.72, 0.63, 1.0) * mended;
}
