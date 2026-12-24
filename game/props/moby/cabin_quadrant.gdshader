shader_type spatial;
// What Ahab's quadrant shows: a round field with the horizon in it, and the sun
// brought down to it by the index arm. It is always noon in the glass.
render_mode unshaded, shadows_disabled;

uniform float height = 1.0; // Of the sun over the horizon in the glass
uniform float shade = 1.0; // The colored glasses, swung in front

void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	at.y = -at.y;
	float far = length(at);
	float roll = 0.03 * sin(TIME * 0.7);
	vec2 sea = vec2(at.x, at.y + roll + at.x * 0.02 * sin(TIME * 0.5));
	vec3 sky = mix(vec3(0.62, 0.74, 0.78), vec3(0.24, 0.42, 0.58), clamp(sea.y + 0.1, 0.0, 1.0));
	float wave = sin(sea.x * 40.0 / (0.12 - min(sea.y, 0.0)) + TIME) * sin(sea.y * 160.0 - TIME * 1.4);
	vec3 water = mix(vec3(0.20, 0.34, 0.38), vec3(0.05, 0.12, 0.17), clamp(-sea.y * 1.4, 0.0, 1.0)) + 0.035 * wave;
	vec3 color = sea.y > 0.0 ? sky : water;
	float sun = length(vec2(sea.x - 0.02, sea.y - height)) - 0.13;
	vec3 fire = vec3(1.0, 0.5, 0.22);
	color = mix(color, fire * 1.5, smoothstep(0.012, -0.012, sun));
	color += fire * 0.55 * exp(-max(sun, 0.0) * 5.0);
	color += fire * 0.4 * step(sea.y, 0.0) * exp(-abs(sea.x - 0.02) * 9.0) * (0.6 + 0.4 * wave) * clamp(1.4 - height, 0.0, 1.0);
	color *= mix(vec3(1.0), vec3(0.95, 0.72, 0.42), shade);
	color *= smoothstep(1.0, 0.72, far) * 0.95 + 0.05;
	if (far > 1.0) {
		discard;
	}
	ALBEDO = color * 0.8;
}
