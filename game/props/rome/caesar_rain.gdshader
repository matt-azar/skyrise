shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
// Rain through the opening in the roof. Every copy is one streak, one unit tall.
uniform float rain = 0.7;
uniform float flash = 0.0;
uniform float drop = 3.4;
varying float loud;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void vertex() {
	float n = float(INSTANCE_ID);
	float beat = TIME * (1.9 + hash(n) * 0.5) + hash(n + 7.0) * 9.0;
	float turn = floor(beat);
	vec3 spot = vec3(hash(n + turn * 1.3) - 0.5, 0.0, hash(n * 1.7 + turn * 2.1) - 0.5) * vec3(2.5, 0.0, 2.5);
	vec3 middle = (MODEL_MATRIX * vec4(spot, 1.0)).xyz;
	vec3 look = CAMERA_POSITION_WORLD - middle;
	vec3 side = normalize(vec3(look.z, 0.0, -look.x));
	float y = drop * (1.0 - fract(beat)) + VERTEX.y * 0.34;
	loud = step(hash(n + 3.0), rain) * smoothstep(0.0, 0.1, y) * smoothstep(drop, drop - 0.2, y);
	vec3 world = middle + side * VERTEX.x * 0.0055 + vec3(0.0, y, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	ALBEDO = vec3(0.16, 0.19, 0.24) + vec3(0.6, 0.65, 0.8) * flash;
	ALPHA = loud * (1.0 - abs(UV.y - 0.5) * 2.0) * 0.8;
}
