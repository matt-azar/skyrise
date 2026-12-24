shader_type spatial;
// Threads of light inside a glass ball. They gather where it is touched.
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform float power = 0.4;
uniform vec3 touch = vec3(0.0); // In view space, from the middle. Zero is untouched.

varying vec3 middle;

void vertex() {
	middle = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	vec4 h = fract(sin(vec4(dot(i, vec2(12.9, 78.2)), dot(i + vec2(1, 0), vec2(12.9, 78.2)), dot(i + vec2(0, 1), vec2(12.9, 78.2)), dot(i + vec2(1, 1), vec2(12.9, 78.2)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec2 p = n.xy;
	float r = length(p);
	float a = atan(p.y, p.x);
	float light = 0.0;
	bool held = dot(touch, touch) > 0.0;
	float toward = atan(touch.y, touch.x);
	for (int i = 0; i < 6; i++) {
		float fi = float(i);
		float way = fi * 1.047 + 0.9 * sin(TIME * (0.31 + fi * 0.07) + fi * 2.1);
		if (held) {
			way = toward + (way - fi * 1.047) * 0.12 + (fi - 2.5) * 0.05;
		}
		way += (noise(vec2(r * 5.0 - TIME * 2.4, fi * 7.0)) - 0.5) * 1.1 * r;
		float off = abs(mod(a - way + PI, TAU) - PI) * max(r, 0.08);
		light += 0.012 / (off + 0.012) * smoothstep(1.0, 0.75, r);
	}
	light += 0.05 / (r + 0.06);
	float rim = pow(1.0 - abs(n.z), 3.0);
	ALBEDO = (vec3(0.62, 0.42, 1.0) * light * 0.55 + vec3(0.25, 0.35, 0.9) * rim * 0.4) * power;
}
