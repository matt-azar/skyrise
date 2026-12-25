// The strip of brown vinyl along the foot of every wall: 90 mm high, with a thin top edge
// and a toe that curves out onto the carpet. Include it after light.gdshaderinc.

vec3 base_strip(vec3 world, vec3 out_of, float along, float high, float px, vec3 eye, vec3 color, sampler2D stains) {
	// How the face leans: up at its top edge, and out again at the toe.
	float lean = 0.85 * smoothstep(0.083, 0.089, high) + 0.55 * (1.0 - smoothstep(0.004, 0.026, high));
	vec3 normal = normalize(mix(out_of, vec3(0.0, 1.0, 0.0), clamp(lean, 0.0, 0.9)));
	vec3 light = room_light(world, normal);
	vec3 marks = texture(stains, vec2(along, high * 3.0)).rgb; // Repeats every meter, so it suits the corridor.
	vec3 fine = texture(stains, vec2(along * 3.0, high * 9.0)).rgb;
	vec3 paint = color * mix(0.90, 1.12, marks.r) * mix(0.96, 1.04, fine.b);
	paint = mix(paint, vec3(0.42, 0.34, 0.22), 0.20 * smoothstep(0.72, 1.0, marks.g) * (1.0 - smoothstep(0.02, 0.07, high))); // Scuffs and dust.
	float join = abs(fract(along / 1.2) - 0.5) * 1.2; // Pieces 1.2 m long.
	paint *= 1.0 - 0.55 * smoothstep(0.0012 + px, 0.0004, join) * (1.0 - smoothstep(0.004, 0.012, px));
	vec3 seen = reflect(eye, normal);
	float shine = smoothstep(0.35, 1.0, seen.y) * 0.06 + pow(1.0 - clamp(-dot(eye, normal), 0.0, 1.0), 4.0) * 0.08;
	float foot = smoothstep(-0.001, 0.007, high);
	return (paint * light + shine * light * mix(0.7, 1.0, fine.r)) * mix(0.45, 1.0, foot);
}
