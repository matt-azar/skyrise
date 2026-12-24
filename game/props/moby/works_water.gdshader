shader_type spatial;
// Black water at the bottom of a cask, with rings, and sometimes something under it.

/// Where it is on its way across, 0 to 1. Outside that there is nothing.
uniform float passing = -1.0;
uniform float dipped = -100.0; // When the dipper last went in, on the same clock as `now`.
uniform float now = 0.0;

varying vec2 place;

void vertex() {
	place = VERTEX.xz;
}

float whale(vec2 at) {
	// Tail to the left, blunt head to the right. It fills most of the cask.
	at.y += 0.02 * sin(at.x * 9.0 - now * 2.0);
	float half_ = 0.075 * sqrt(clamp(1.0 - pow(clamp((at.x + 0.02) / 0.24, -1.0, 1.0), 2.0), 0.0, 1.0)) + 0.018 * smoothstep(-0.05, 0.2, at.x);
	float body = 1.0 - smoothstep(half_ * 0.55, half_ + 0.018, abs(at.y));
	body *= smoothstep(-0.27, -0.23, at.x) * (1.0 - smoothstep(0.215, 0.25, at.x));
	float tail = (1.0 - smoothstep(0.0, 0.03, abs(at.x + 0.3 + abs(at.y) * 0.45) - 0.012)) * (1.0 - smoothstep(0.08, 0.12, abs(at.y)));
	return clamp(body + tail, 0.0, 1.0);
}

void fragment() {
	float far = length(place - vec2(0.0, 0.03));
	float since = now - dipped;
	float ring = sin((far - since * 0.22) * 95.0) * exp(-abs(far - since * 0.22) * 16.0) * exp(-since * 1.1) * step(0.0, since);
	vec2 tilt = normalize(place + 0.0001) * ring * 0.3 + vec2(sin(place.y * 26.0 + now * 0.9), cos(place.x * 21.0 - now * 0.7)) * 0.012;
	NORMAL = normalize((VIEW_MATRIX * vec4(tilt.x, 1.0, tilt.y, 0.0)).xyz);
	vec2 under = place + tilt * 0.12;
	vec2 swum = vec2(under.x - mix(-0.75, 0.75, passing), under.y - 0.03 + 0.02 * passing);
	float pale = whale(swum) * step(0.0, passing) * step(passing, 1.0);
	ALBEDO = vec3(0.008, 0.014, 0.014);
	EMISSION = vec3(0.34, 0.40, 0.38) * pale * 0.55;
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
}
