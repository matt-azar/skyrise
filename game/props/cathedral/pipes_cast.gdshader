shader_type spatial;
// The sheet of organ metal on the casting bench: liquid behind the box, then crystals creep in as it sets.

uniform float poured = 0.0; // How far along the bench the metal has been drawn, 0 to 1.
uniform float set_ = 0.0; // 0 is liquid, 1 is cold.
uniform float tin = 0.5; // The part that is tin.
uniform float waves = 0.0; // Left by an uneven hand.
uniform float worked = 0.0; // Planed bright.
uniform float length_ = 2.6;

varying vec2 at;

void vertex() {
	at = UV;
	VERTEX.y += waves * 0.004 * sin(UV.x * 70.0) * step(UV.x, poured);
}

float cells(vec2 p) {
	vec2 base = floor(p);
	float near = 1.0;
	float next = 1.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cell = floor(base + vec2(float(x), float(y)) + 0.5);
			vec2 spot = cell + 0.5 + 0.42 * sin(6.283 * fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5));
			float far = distance(p, spot);
			if (far < near) {
				next = near;
				near = far;
			} else {
				next = min(next, far);
			}
		}
	}
	return next - near;
}

void fragment() {
	if (at.x > poured + 0.006 * sin(at.y * 40.0)) {
		discard;
	}
	vec3 plain = mix(vec3(0.27, 0.29, 0.33), vec3(0.46, 0.5, 0.57), smoothstep(0.1, 0.95, tin));
	float spotty = smoothstep(0.28, 0.42, tin) * (1.0 - smoothstep(0.6, 0.75, tin));
	// The front end was poured last, so it sets last.
	float cold = clamp(set_ * 1.7 - at.x * 0.7, 0.0, 1.0);
	float edge = cells(at * vec2(length_, 0.62) * 44.0);
	float grown = smoothstep(1.0 - cold, 1.12 - cold, 1.0 - edge * 0.75) * cold;
	vec3 sheet = plain * mix(1.0, mix(1.14, 0.72, smoothstep(0.45, 0.0, edge) * grown), spotty * grown * (1.0 - worked * 0.55));
	ALBEDO = mix(vec3(0.75, 0.76, 0.78), sheet, cold);
	METALLIC = mix(0.7, 0.5, cold);
	ROUGHNESS = mix(0.05, mix(0.5, 0.2, worked), cold);
	vec3 way = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	EMISSION = mix(vec3(0.2, 0.2, 0.22) * smoothstep(-0.2, 0.9, sin(way.x * 9.0) * 0.5 + way.z), sheet * vec3(0.1, 0.12, 0.16) * (1.0 + worked), cold);
	if (waves > 0.0) {
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(waves * 0.12 * cos(at.x * 70.0), 0.0, 0.0, 0.0)).xyz);
	}
}
