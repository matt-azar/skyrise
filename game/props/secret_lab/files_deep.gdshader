shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A square shaft going down and down, with a lamp every so often.

uniform float penny = -1.0; // How far a penny has fallen, or less than 0.
varying vec3 eye;
varying vec3 at;
uniform vec2 across = vec2(0.6, 0.5);

void vertex() {
	at = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 way = normalize(at - eye); // The mouth lies flat, and it goes toward -Y.
	vec2 wall = (sign(way.xz) * across * 0.5 - at.xz) / way.xz;
	float far = min(wall.x, wall.y);
	vec3 hit = at + way * far;
	float down = -hit.y;
	float side = wall.x < wall.y ? hit.z : hit.x;
	float course = abs(fract(down * 5.0) - 0.5);
	float joint = abs(fract(side * 5.0 + 0.5 * floor(down * 5.0)) - 0.5);
	vec3 color = vec3(0.42, 0.40, 0.36) * (0.8 + 0.2 * step(0.04, course) * step(0.02, 0.5 - joint));
	color *= 0.75 + 0.25 * step(course, 0.46);
	float lamp = fract(down / 2.4) * 2.4;
	float lit = exp(-down * 0.9) + 0.75 * exp(-abs(lamp - 1.2) * 3.0) * exp(-down * 0.09) * step(1.0, down);
	color *= lit;
	color += vec3(1.0, 0.86, 0.6) * smoothstep(0.03, 0.015, length(vec2(side, lamp - 1.2))) * step(1.0, down) * exp(-down * 0.06);
	if (penny >= 0.0) {
		float t = (penny + at.y - at.y) / max(-way.y, 0.05);
		vec2 there = at.xz + way.xz * t;
		color = mix(color, vec3(0.9, 0.55, 0.3) * exp(-penny * 0.08), smoothstep(0.012, 0.009, length(there - vec2(0.03, 0.02))) * step(t, far + 0.05));
	}
	ALBEDO = color;
}
