shader_type spatial;
// Somebody made of brighter smoke, who gathers, burns along the edges and bursts like a bubble.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler3D smoke_noise : repeat_enable, filter_linear;
uniform vec3 color : source_color = vec3(1.0, 0.78, 0.58);
uniform vec3 deep : source_color = vec3(0.55, 0.30, 0.62);
uniform float strength = 0.0;
uniform float burst = 0.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	vec3 there = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 n = textureLod(smoke_noise, there * 0.22 + vec3(0.0, -TIME * 0.04, 0.0), 0.0).rgb;
	// It wavers, more toward the hem, and flies apart when it bursts.
	there += (n - 0.5) * vec3(0.10, 0.05, 0.10) * (1.0 + 2.5 * smoothstep(0.9, 0.0, VERTEX.y)) * (1.3 - strength * 0.6);
	there += (facing * (0.5 + n.r) + (n - 0.5) * 1.6 + vec3(0.0, 0.5, 0.0)) * burst * burst * 1.1;
	at = there;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(there, 1.0)).xyz;
}

void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 n = normalize(facing);
	float edge = pow(abs(1.0 - abs(dot(n, view))), 1.7);
	vec4 a = textureLod(smoke_noise, at * 0.55 + vec3(0.0, -TIME * 0.10, TIME * 0.02), 0.0);
	vec4 b = textureLod(smoke_noise, at * 1.7 + vec3(0.03 * TIME, -TIME * 0.16, 0.0), 0.0);
	float wisp = a.r * 0.6 + b.r * 0.4;
	float lit = clamp(dot(n, normalize(vec3(0.3, 0.8, 0.35))) * 0.5 + 0.5, 0.0, 1.0);
	float shown = smoothstep(1.0 - strength * 1.05, 1.25 - strength * 0.95, wisp + 0.18);
	vec3 made = mix(deep, color, clamp(lit * 0.7 + edge * 0.8, 0.0, 1.0)) * (edge * 0.85 + lit * lit * COLOR.r * 0.42) * (0.45 + 0.9 * wisp);
	made += color * b.b * a.b * 0.8 * edge;
	ALBEDO = made * shown * (1.0 - smoothstep(0.25, 1.0, burst)) * (1.0 + burst * 2.5) * smoothstep(0.5, 1.6, distance(CAMERA_POSITION_WORLD, at)) * 0.9;
}
