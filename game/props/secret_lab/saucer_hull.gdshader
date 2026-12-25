shader_type spatial;
// The craft from outside: three mantles that wind round it and don't quite meet, with
// light between them. The hatch isn't a door. The hull is just not there while it is open.

uniform float open = 1.0;
uniform float glow = 0.4;
uniform float pulse = 0.0; // Runs from the crown to the rim and under, 0 to 1.
uniform vec3 violet : source_color = vec3(0.62, 0.50, 1.0);

varying vec3 place;

float hatch(vec3 p) {
	vec3 q = vec3(abs(p.x) - 0.72, 2.75 - p.z, p.y - 2.5);
	const float R = 0.24;
	vec3 e = max(q + R, 0.0);
	return max(length(e) - R, max(q.x, max(q.y, q.z))) + (1.0 - open) * 0.95;
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	float lip = 0.0;
	if (place.z > 1.5 && place.y < 2.66 && open > 0.02) {
		float edge = hatch(place);
		if (edge < 0.0) {
			discard;
		}
		lip = exp(-edge / 0.022) * smoothstep(0.02, 0.2, open);
	}
	float r = length(place.xz);
	float turn = atan(place.x, place.z) / TAU;
	float along = UV.x;
	float f = fract(3.0 * turn + 1.3 * along);
	float beside = f < 0.5 ? 1.0 : -1.0;
	float d = min(f, 1.0 - f) / 3.0 * TAU * r * 0.8;
	vec3 round = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(place.z, 0.0, -place.x, 0.0)).xyz + vec3(1e-5));

	// Each mantle swells between its seams and dives under the next one.
	float near = smoothstep(0.05, 0.6, r);
	vec3 n = NORMAL + round * near * ((f - 0.5) * 0.22 - beside * exp(-d / 0.05) * 0.35);
	NORMAL = normalize(n);

	float wide = (0.006 + 0.030 * pow(0.5 + 0.5 * sin(along * 17.0 + floor(3.0 * turn + 1.3 * along) * 2.1), 2.0)) * smoothstep(0.0, 1.2, r);
	float w = max(fwidth(r), 0.001);
	float gap = 1.0 - smoothstep(wide, wide + w * 1.5, d);
	gap *= min(1.0, wide * 2.0 / w); // Far away the light thins out instead of flickering.
	float halo = exp(-d / 0.09) * 0.10 + exp(-d / 0.4) * 0.03;
	float wave = exp(-pow((along - pulse) * 9.0, 2.0)) * step(0.001, pulse) * step(pulse, 0.999);

	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 pearl = mix(vec3(0.40, 0.41, 0.44), vec3(0.50, 0.44, 0.60), pow(rim, 2.0));
	pearl = mix(pearl, vec3(0.36, 0.47, 0.47), 0.35 * smoothstep(0.3, 0.7, rim) * (1.0 - smoothstep(0.7, 1.0, rim)));
	ALBEDO = pearl * (1.0 - gap);
	METALLIC = 0.62;
	ROUGHNESS = 0.36;
	SPECULAR = 0.5;
	EMISSION = violet * (gap * (1.2 + glow * 4.0) + halo * (0.3 + glow * 1.6) + lip * (0.8 + glow) + wave * 0.6);
	// Under it, the field gathers.
	EMISSION += violet * smoothstep(0.35, 0.1, along) * max(glow - 0.5, 0.0) * 0.35;
}
