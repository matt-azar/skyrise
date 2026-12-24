shader_type spatial;
// Floats of a lane rope, riding on the waves.

uniform float clock = 0.0;
uniform float waves = 0.0;
uniform float out_to = 1.0; // How far the rope is drawn out from the south end, 0 to 1.

varying vec3 paint;

float swell(vec2 at) {
	return waves * (sin(at.y * 1.15 + clock * 2.1) * 0.62 + sin(at.y * 2.3 + at.x * 0.7 + clock * 3.1) * 0.25
			+ sin(at.x * 1.3 - clock * 1.4) * 0.13);
}

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	float along = (12.45 - middle.z) / 24.9;
	float shown = step(along, out_to);
	VERTEX *= shown;
	// Straight to the shader's own space: the instances are never turned.
	VERTEX.y += swell(middle.xz) + sin(middle.z * 2.1 + clock * 1.3 + middle.x) * 0.006;
	paint = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	ALBEDO = paint;
	ROUGHNESS = 0.35;
}
