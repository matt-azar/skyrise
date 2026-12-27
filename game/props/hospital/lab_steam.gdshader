shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
// A wisp of steam that faces the viewer.

uniform float amount = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(hash(floor(i + vec2(0.0, 1.0) + 0.5)), hash(floor(i + vec2(1.0) + 0.5)), f.x), f.y);
}

void vertex() {
	vec3 middle = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 way = CAMERA_POSITION_WORLD - middle;
	way.y = 0.0;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), normalize(way)));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(middle + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0), 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = TIME;
	p.x += 0.35 * p.y * (noise(vec2(p.y * 3.0 - t * 0.8, 2.0)) - 0.5) * 2.0;
	float wide = 0.12 + 0.6 * p.y;
	float a = smoothstep(wide, 0.0, abs(p.x)) * smoothstep(0.0, 0.12, p.y) * smoothstep(1.0, 0.35, p.y);
	a *= 0.35 + 0.9 * noise(vec2(p.x * 3.0, p.y * 4.0 - t * 1.3));
	ALBEDO = vec3(0.95, 0.92, 0.87);
	ALPHA = clamp(a * 0.42 * amount, 0.0, 1.0);
}
