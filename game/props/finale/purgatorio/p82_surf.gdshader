shader_type spatial;
// Foam along the beach far below. COLOR.r goes from the sand (0) out to the sea (1).
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float torn = texture(clouds, at.xz / 40.0).g * 0.6 + texture(clouds, at.xz / 13.0).g * 0.4;
	float out_ = COLOR.r + (torn - 0.5) * 0.3;
	float waves = 0.0;
	for (int i = 0; i < 3; i++) {
		float come = fract(-TIME * 0.045 + float(i) / 3.0 + texture(clouds, at.xz / 420.0).r * 1.7);
		waves += smoothstep(0.10, 0.0, abs(out_ - come * 0.9)) * (1.0 - come) * 1.1;
	}
	vec3 shallow = vec3(0.10, 0.42, 0.46);
	float foam = clamp(waves * smoothstep(0.3, 0.6, torn), 0.0, 1.0);
	ALBEDO = mix(shallow, vec3(1.0, 0.98, 0.95), foam);
	ALPHA = max(foam * 0.95, 0.72 * smoothstep(1.0, 0.1, COLOR.r)) * smoothstep(0.0, 0.06, COLOR.r) * smoothstep(1.0, 0.85, COLOR.r);
}
