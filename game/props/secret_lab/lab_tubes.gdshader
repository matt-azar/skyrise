shader_type spatial;
// A fluorescent fitting seen from below: two tubes behind white louvers, in a steel tray.

uniform vec3 glow : source_color = vec3(1.0, 0.98, 0.9);
uniform float strength = 2.0;
const vec2 HALF = vec2(0.625, 0.16);
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 off = HALF - abs(at.xz);
	float side = min(off.x, off.y);
	float wide = max(fwidth(at.x) + fwidth(at.z), 0.0004);
	float open = smoothstep(0.016, 0.016 + wide, side) * step(0.5, abs(normalize(cross(dFdx(at), dFdy(at)) + vec3(0.0, 1e-9, 0.0)).y));
	float tube = exp(-pow((abs(at.z) - 0.07) / 0.026, 2.0));
	float slat = smoothstep(0.004 + wide, 0.001, abs(fract(at.x / 0.052 + 0.5) - 0.5) * 0.052) * clamp(0.012 / wide, 0.0, 1.0);
	float spine = smoothstep(0.007 + wide, 0.004, abs(at.z));
	float lit = mix(0.42, 1.35, tube) * (1.0 - 0.45 * slat) * (1.0 - 0.5 * spine);
	ALBEDO = vec3(0.82, 0.81, 0.76);
	EMISSION = glow * strength * mix(0.05, lit, open);
	ROUGHNESS = 0.5;
}
