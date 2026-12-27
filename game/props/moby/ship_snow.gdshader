shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Snow, worked out from each flake's number, so nothing moves on the processor. Half of it falls
// over the ship and half outside the south windows. Measured from the floor's plan.

varying float tone;

float dice(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	float id = float(INSTANCE_ID);
	bool outside = mod(id, 2.0) > 0.5;
	vec3 low = outside ? vec3(-24.0, -5.0, 15.4) : vec3(-19.8, -1.2, 4.7);
	vec3 high = outside ? vec3(24.0, 11.0, 23.0) : vec3(19.8, 9.15, 14.7);
	vec3 span = high - low;
	vec3 r = vec3(dice(id + 0.17), dice(id * 1.7 + 3.1), dice(id * 2.3 + 9.7));
	vec3 p = low + r * span;
	float fall = (outside ? 0.9 : 0.42) * (0.75 + 0.5 * dice(id * 3.1));
	p.y = high.y - mod(r.y * span.y + TIME * fall, span.y);
	p.x += sin(TIME * 0.45 + r.x * 40.0) * 0.3 + sin(TIME * 1.1 + r.z * 40.0) * 0.07;
	p.z = clamp(p.z + cos(TIME * 0.38 + r.y * 40.0) * 0.22, low.z, high.z);
	vec4 seen = VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0);
	float size = mix(0.007, 0.015, dice(id * 5.3)) * smoothstep(0.35, 1.2, -seen.z);
	if (outside) {
		size *= 1.5;
	} else if (p.y < 0.03 && abs(p.z - 9.4) < 3.9 && p.x > -17.2 && p.x < 14.3) {
		size = 0.0; // It lies on her deck, and none falls through into the hold.
	}
	seen.xy += VERTEX.xy * size * 2.0;
	POSITION = PROJECTION_MATRIX * seen;
	tone = 0.8 + 0.3 * dice(id * 7.7);
}

void fragment() {
	if (distance(UV, vec2(0.5)) > 0.5) {
		discard;
	}
	ALBEDO = vec3(0.44, 0.52, 0.64) * tone;
}
