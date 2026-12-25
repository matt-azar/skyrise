shader_type spatial;
// A small flame that always faces the player. One quad for each, whose custom data are how large it is now and its own time.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float energy = 2.2;

varying float size;
varying float own;

void vertex() {
	size = INSTANCE_CUSTOM.x;
	own = INSTANCE_CUSTOM.y * 30.0;
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 aside = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - at) + vec3(1e-12));
	float tall = length(MODEL_MATRIX[1].xyz) * max(size, 0.001);
	vec3 there = at + (aside * VERTEX.x * 0.55 + vec3(0.0, 1.0, 0.0) * (VERTEX.y + 0.72)) * tall;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(there, 1.0));
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = TIME * 1.7 + own;
	p.x += (sin(t * 3.1 + p.y * 4.0) * 0.10 + sin(t * 7.3 + p.y * 9.0) * 0.045) * p.y * 1.4;
	float high = 0.86 + 0.08 * sin(t * 5.0);
	float y = clamp(p.y / high, 0.0, 1.0);
	float wide = 0.44 * pow(abs(y + 0.02), 0.45) * pow(abs(1.0 - y), 0.75) * 1.6;
	float body = smoothstep(wide, wide * 0.25, abs(p.x)) * step(p.y, high);
	float heart = smoothstep(wide * 0.6, 0.0, abs(p.x)) * smoothstep(0.75, 0.15, y);
	float root = smoothstep(0.16, 0.0, y) * body;
	vec3 color = mix(vec3(1.0, 0.38, 0.06), vec3(1.0, 0.78, 0.32), heart) * body + vec3(1.0, 0.95, 0.8) * heart * 0.9;
	color = mix(color, vec3(0.12, 0.25, 0.9) * body, root * 0.7);
	ALBEDO = color * energy;
	ALPHA = step(0.02, size);
}
