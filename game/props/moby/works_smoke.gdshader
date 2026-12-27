shader_type spatial;
// Greasy smoke from the flues, on one sheet that turns to the eye.
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;

uniform float strength = 0.0;
uniform float seed = 0.0;

float random(vec2 at) {
	at = round(at * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	at = fract(at * vec2(123.34, 456.21));
	at += dot(at, at + 45.32);
	return fract(at.x * at.y);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(random(cell), random(floor(cell + vec2(1, 0) + 0.5)), part.x), mix(random(floor(cell + vec2(0, 1) + 0.5)), random(floor(cell + vec2(1, 1) + 0.5)), part.x), part.y);
}

void vertex() {
	vec3 side = normalize(cross(vec3(0, 1, 0), CAMERA_POSITION_WORLD - NODE_POSITION_WORLD));
	vec3 at = NODE_POSITION_WORLD + side * VERTEX.x + vec3(0, VERTEX.y, 0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	float up = 1.0 - UV.y;
	float lean = (noise(vec2(up * 2.0 - TIME * 0.35, seed)) - 0.5) * 0.7 * up;
	float wide = mix(0.09, 0.42, pow(up, 0.75));
	float across = abs(UV.x - 0.5 - lean) / wide;
	float billow = noise(vec2(UV.x * 5.0 + seed, up * 9.0 - TIME * 1.1)) * 0.6 + noise(vec2(UV.x * 13.0, up * 20.0 - TIME * 1.9)) * 0.4;
	float body = smoothstep(1.0, 0.2, across + (billow - 0.5) * 0.9);
	// Lit from below by the fire.
	ALBEDO = mix(vec3(0.30, 0.12, 0.04), vec3(0.045, 0.045, 0.05), smoothstep(0.0, 0.22, up));
	ALPHA = body * strength * 0.62 * smoothstep(0.0, 0.03, up) * smoothstep(1.0, 0.35, up) * (0.55 + billow * 0.6);
}
