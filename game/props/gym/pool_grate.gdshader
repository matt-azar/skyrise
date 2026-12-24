shader_type spatial;
// The grating over the gutter: dark slots across a white strip.

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Slots run across the strip, whichever way that lies.
	float along = abs(world.x - 14.35) > 3.95 ? world.z : world.x;
	float width = max(fwidth(along) / 0.03, 0.001);
	float slot = clamp((abs(fract(along / 0.03) - 0.5) - 0.22) / width + 0.5, 0.0, 1.0);
	slot = mix(slot, 0.56, smoothstep(0.5, 1.5, width));
	ALBEDO = mix(vec3(0.03, 0.05, 0.07), vec3(0.72, 0.73, 0.71), slot);
	ROUGHNESS = 0.5;
}
