// What everything outdoors on the Moon shares.


uniform sampler2D near_map : filter_linear, repeat_disable; // normal x, normal z, sunlight, paleness
const float NEAR_SIZE = 615.0; // 1025 texels of 0.6 m

vec2 near_uv(vec2 plan) {
	return plan / NEAR_SIZE + 0.5;
}

// Moon dust throws light back the way it came, and looks nearly flat.
float dust(vec3 normal, vec3 light, vec3 view) {
	float in_light = max(dot(normal, light), 0.0);
	float out_to_eye = max(dot(normal, view), 0.0);
	float seeliger = 2.0 * in_light / max(in_light + out_to_eye, 0.05);
	float back = max(dot(light, view), 0.0);
	return mix(in_light * 1.5, seeliger * 0.62, 0.45) * (1.0 + 0.45 * pow(back, 10.0));
}
