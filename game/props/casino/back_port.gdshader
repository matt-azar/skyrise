shader_type spatial;
// The edges of the lock's three brass wheels behind a little window, each with its notch.
// `off` is how far each notch is from the fence, in marks.

uniform vec3 off = vec3(20.0, -20.0, 5.0);

void fragment() {
	float row = (1.0 - UV.y) * 3.0;
	int wheel = 2 - int(clamp(floor(row), 0.0, 2.0));
	float y = fract(row);
	float marks = (UV.x - 0.5) * 34.0; // What the window shows of a wheel
	float at = marks - off[wheel];
	float curve = sqrt(max(1.0 - pow((UV.x - 0.5) * 1.9, 2.0), 0.0));
	float notch = 1.0 - smoothstep(1.5, 1.8, abs(mod(at + 50.0, 100.0) - 50.0));
	float tick = 1.0 - smoothstep(0.1, 0.22, abs(mod(at + 2.5, 5.0) - 2.5));
	tick *= step(0.72, y);
	float rim = smoothstep(0.05, 0.1, y) * (1.0 - smoothstep(0.9, 0.95, y));
	vec3 brass = vec3(0.42, 0.26, 0.09) * (0.35 + 0.65 * curve);
	brass = mix(brass, vec3(0.1, 0.06, 0.03), tick);
	brass = mix(brass, vec3(0.005), notch * step(0.3, y));
	ALBEDO = mix(vec3(0.01), brass, rim);
	EMISSION = ALBEDO * 0.35;
	METALLIC = 0.0;
	ROUGHNESS = 0.5;
}
