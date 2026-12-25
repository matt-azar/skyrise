shader_type spatial;
// The thin skin round a vision, which breaks "in fashion of a bubble in which the water it was made of fails".
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler3D smoke_noise : repeat_enable, filter_linear;
uniform float strength = 0.0;
uniform float burst = 0.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	VERTEX *= 1.0 + burst * 0.22 + 0.012 * sin(TIME * 1.7 + VERTEX.y * 5.0) + 0.012 * sin(TIME * 2.3 + VERTEX.x * 6.0);
}

void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float edge = pow(abs(1.0 - abs(dot(normalize(facing), view))), 3.0);
	float film = textureLod(smoke_noise, at * 0.3 + vec3(0.0, TIME * 0.05, 0.0), 0.0).g;
	vec3 colors = 0.5 + 0.5 * cos(6.2831 * (film * 2.2 + edge * 0.8 + vec3(0.0, 0.33, 0.62)));
	float holes = smoothstep(burst * 1.5 - 0.35, burst * 1.5, textureLod(smoke_noise, at * 0.7, 0.0).r + 0.02);
	vec3 way = reflect(-view, normalize(facing));
	float glint = pow(max(dot(way, normalize(vec3(0.5, 0.75, 0.3))), 0.0), 90.0);
	ALBEDO = (mix(vec3(0.9, 0.75, 0.66), colors, 0.55) * edge * 0.42 + vec3(1.0, 0.9, 0.75) * glint * 0.8) * strength * holes * (1.0 + burst * 2.0);
}
