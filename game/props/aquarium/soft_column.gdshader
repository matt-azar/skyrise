shader_type spatial;
// The lit water in a round column, painted on its far wall, so that nothing
// has to be blended but the jellies.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(0.02, 0.12, 0.35);
uniform vec3 song_color : source_color = vec3(1.0);
uniform vec3 light_color : source_color = vec3(1.0);
uniform float bright = 1.0;
uniform float glow = 0.0;
uniform float sing = 0.0;
uniform float strike = -9.0;
uniform vec3 middle;
uniform float low = 0.6;
uniform float high = 2.95;

varying vec3 world;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 way = normalize(world.xz - CAMERA_POSITION_WORLD.xz);
	vec2 out_way = normalize(world.xz - middle.xz);
	float thick = max(dot(way, out_way), 0.0); // 1 through the middle, 0 at the edges.
	float y = world.y - middle.y;
	float up = clamp((y - low) / (high - low), 0.0, 1.0);
	float from_top = exp(-(1.0 - up) * 2.0);
	float from_foot = exp(-up * 4.5);
	// Soft shafts from the lamp in the head.
	float turn = atan(out_way.y, out_way.x);
	float shafts = 0.5 + 0.5 * sin(turn * 9.0 + TIME * 0.13 + sin(turn * 4.0 - TIME * 0.09) * 1.6);
	float body = mix(0.12, 1.0, thick * thick);
	vec3 water = color * light_color * body * (0.38 + from_top * (1.15 + 0.55 * shafts) + from_foot * 0.55);
	water *= max(bright, 0.04) + glow * 0.12;
	// The song: slow rings climbing, and one quick one from the touch.
	float rings = pow(0.5 + 0.5 * sin(y * 8.0 - TIME * 3.0), 5.0);
	float ripple = exp(-pow((world.y - strike) * 3.6, 2.0));
	water += song_color * body * (sing * (0.10 + 0.26 * rings + 0.25 * from_foot) + ripple * 0.55);
	// Specks adrift.
	vec2 cell = vec2(turn * 14.0, y * 22.0 + TIME * 0.12);
	vec2 inside = fract(cell) - 0.5;
	float speck = step(0.93, grain(floor(cell))) * smoothstep(0.16, 0.04, length(inside + 0.25 * sin(floor(cell).yx * 7.0)));
	water += vec3(0.5, 0.7, 0.9) * speck * 0.12 * body * (bright + glow * 0.3);
	ALBEDO = water;
}
