shader_type spatial;
// Reeded glass with the end of a violet evening behind it. The levels are 5 m apart, so the height on this one is
// known from the height in the world.
render_mode unshaded;

uniform vec3 low : source_color = vec3(0.86, 0.42, 0.48);
uniform vec3 middle : source_color = vec3(0.45, 0.28, 0.62);
uniform vec3 high : source_color = vec3(0.13, 0.12, 0.36);
uniform float strength = 0.8;

varying vec3 at;
varying vec3 across;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	across = mat3(MODEL_MATRIX) * vec3(NORMAL.z, 0.0, -NORMAL.x);
}

void fragment() {
	float up = mod(at.y - 1.0, 5.0);
	float along = dot(at, across);
	float reed = fract(along / 0.045) - 0.5;
	float far = distance(CAMERA_POSITION_WORLD, at);
	float seen = smoothstep(9.0, 3.0, far);
	// Each reed is a lens, so it shows the sky and the roofs beyond a little lower or higher than its neighbor.
	float bend = reed * reed * 0.8 * seen;
	float t = clamp((up - 0.6 + bend + 0.10 * sin(along * 1.7) + 0.05 * sin(along * 4.3 + up)) / 3.2, 0.0, 1.0);
	vec3 sky = mix(mix(low, middle, smoothstep(0.0, 0.45, t)), high, smoothstep(0.35, 1.0, t));
	sky *= mix(1.0, 0.82 + 0.5 * (0.25 - reed * reed) + 0.25 * smoothstep(0.32, 0.5, reed), seen);
	ALBEDO = sky * strength;
}
