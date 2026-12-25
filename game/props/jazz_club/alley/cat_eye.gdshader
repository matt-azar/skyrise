shader_type spatial;
render_mode specular_schlick_ggx;
// A cat's eye: a slit in green and gold, that gives light back from the dark, and a lid.
uniform float shut = 0.0;
uniform float wide = 0.45; // The pupil
uniform float shine = 0.35;
varying vec3 way;

void vertex() {
	way = normalize(VERTEX);
}

void fragment() {
	vec2 p = way.xy / 0.62;
	float r = length(p);
	float pupil = length(vec2(p.x / mix(0.16, 0.7, wide), p.y / 0.92));
	vec3 iris = mix(vec3(0.72, 0.62, 0.12), vec3(0.28, 0.52, 0.16), smoothstep(0.35, 1.0, r));
	iris *= 0.75 + 0.25 * sin(atan(p.y, p.x) * 34.0);
	vec3 color = mix(vec3(0.006), iris, smoothstep(0.86, 1.05, pupil));
	color = mix(color, vec3(0.02, 0.016, 0.014), smoothstep(0.98, 1.08, r));
	float lid = step(mix(1.1, -1.1, shut), way.y * 1.25) + step(way.y * 1.25, mix(-1.1, -0.2, shut));
	lid = clamp(lid, 0.0, 1.0);
	ALBEDO = mix(color, vec3(0.03, 0.027, 0.028), lid);
	EMISSION = (color * 0.8 + vec3(0.25, 0.42, 0.12) * smoothstep(1.0, 0.7, pupil) * shine) * shine * (1.0 - lid);
	ROUGHNESS = mix(0.06, 0.9, lid);
	SPECULAR = mix(0.7, 0.2, lid);
}
