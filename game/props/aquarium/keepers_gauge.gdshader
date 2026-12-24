shader_type spatial;
// The face of a pressure gauge: 0 to 100 over three quarters of a circle, with
// the good part painted green.

uniform vec2 good = vec2(0.52, 0.64);
uniform float lit = 0.35;

const float SWEEP = 2.356;

void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	at.y = -at.y;
	float out_ = length(at);
	float angle = atan(at.x, at.y); // 0 at the top, positive to the right.
	float amount = (angle + SWEEP) / (2.0 * SWEEP);
	float soft = fwidth(out_) + 0.002;
	vec3 color = vec3(0.86, 0.83, 0.72) * (1.0 - 0.25 * pow(out_, 5.0));
	float ring = smoothstep(soft, 0.0, abs(out_ - 0.83) - 0.045) * step(0.0, amount) * step(amount, 1.0);
	color = mix(color, vec3(0.55, 0.12, 0.07), ring * step(0.8, amount));
	color = mix(color, vec3(0.08, 0.42, 0.18), ring * step(good.x, amount) * step(amount, good.y));
	for (int i = 0; i < 2; i++) {
		float steps = i == 0 ? 50.0 : 10.0;
		float near = (amount * steps - round(amount * steps)) / steps * 2.0 * SWEEP * out_;
		float width = i == 0 ? 0.005 : 0.012;
		float from = i == 0 ? 0.8 : 0.72;
		float tick = smoothstep(soft, 0.0, abs(near) - width) * step(from, out_) * step(out_, 0.9) * step(-0.004, amount) * step(amount, 1.004);
		color = mix(color, vec3(0.05, 0.05, 0.06), tick);
	}
	if (out_ > 1.0) {
		discard;
	}
	ALBEDO = color;
	ROUGHNESS = 0.35;
	EMISSION = color * vec3(1.0, 0.86, 0.6) * lit;
}
