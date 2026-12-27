shader_type spatial;
render_mode unshaded, shadows_disabled;
// The painted dusk over the cloister's garden: pale in the west, deep blue in the east, with a few
// stars. It lights nothing by itself. The floor's data has the light that seems to come from it.

varying vec3 world;

float dice(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

float cloud(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(dice(cell), dice(floor(cell + vec2(1, 0) + 0.5)), part.x), mix(dice(floor(cell + vec2(0, 1) + 0.5)), dice(floor(cell + vec2(1, 1) + 0.5)), part.x), part.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz;
	float east = smoothstep(-19.0, -13.0, at.x);
	vec3 color = mix(vec3(0.42, 0.40, 0.52), vec3(0.13, 0.20, 0.40), east);
	color = mix(color, vec3(0.62, 0.46, 0.44), (1.0 - smoothstep(-19.5, -17.2, at.x)) * 0.55);
	float streak = cloud(vec2(at.x * 1.7 + at.y * 0.35, at.y * 0.42)) * 0.65 + cloud(vec2(at.x * 4.1, at.y * 1.1 + 7.0)) * 0.35;
	color = mix(color, mix(vec3(0.60, 0.47, 0.50), vec3(0.24, 0.29, 0.46), east), smoothstep(0.5, 0.85, streak) * 0.55);
	vec2 cell = floor(at * 2.6);
	vec2 spot = vec2(dice(cell), dice(cell + 31.0)) * 0.7 + 0.15;
	float star = step(0.72, dice(cell + 57.0)) * smoothstep(0.045, 0.012, length(fract(at * 2.6) - spot)) * smoothstep(0.25, 0.8, east);
	color += star * vec3(0.55, 0.55, 0.5) * (1.0 - smoothstep(0.45, 0.8, streak));
	ALBEDO = color * color * 0.95;
}
