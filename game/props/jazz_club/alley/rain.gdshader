shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
// Rain from a pipe with holes in it, and strings of water off the edge of the tin. Every copy is one
// streak, one unit tall.
uniform float rain = 0.0;
uniform float top = 4.94;
uniform vec4 area = vec4(-1.38, 0.4, 1.38, 1.5); // x, z, x, z
uniform vec2 bottom = vec2(2.78, 2.5); // The height of what it hits, at z 0.02 and at z 1.72.
uniform float edge = 0.0; // Falls from the awning's edge instead.
varying float loud;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void vertex() {
	float n = float(INSTANCE_ID);
	float beat = TIME * mix(2.6 + hash(n) * 0.6, 1.55 + hash(n) * 0.25, edge) + hash(n + 7.0) * 9.0;
	float turn = floor(beat) * (1.0 - edge * 0.999);
	vec3 spot = vec3(mix(area.x, area.z, hash(n + turn * 1.3)), 0.0, mix(area.y, area.w, hash(n * 1.7 + turn * 2.1)));
	spot.z = mix(floor(hash(n * 1.7 + turn * 2.1) * 3.0) * 0.5 + 0.45 + (hash(n + turn) - 0.5) * 0.08, 1.76, edge); // Under one of three pipes
	spot.x = mix(spot.x, -1.25 + 0.104 * floor(hash(n + 1.0) * 25.0), edge);
	float low = mix(mix(bottom.x, bottom.y, clamp(spot.z / 1.72, 0.0, 1.0)), 0.02, edge);
	float high = mix(top, 2.47, edge);
	float t = fract(beat);
	float y = mix(high, low, mix(t, t * t, 0.4 + 0.5 * edge)) + VERTEX.y * mix(0.3, 0.2, edge);
	vec3 middle = (MODEL_MATRIX * vec4(spot, 1.0)).xyz;
	vec3 look = CAMERA_POSITION_WORLD - middle;
	vec3 side = normalize(vec3(look.z, 0.0, -look.x));
	loud = step(hash(n + 3.0), rain) * smoothstep(low, low + 0.1, y) * smoothstep(high + 0.05, high - 0.1, y);
	vec3 world = middle + side * VERTEX.x * 0.007 + vec3(0.0, y, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	ALBEDO = vec3(0.34, 0.33, 0.38);
	ALPHA = loud * (1.0 - abs(UV.y - 0.5) * 2.0) * 0.75;
}
