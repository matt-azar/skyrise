shader_type spatial;
// Polished brass that looks like metal without a reflection of the room: a few soft lights and a
// horizon are painted into what it would mirror. UV.x says how hidden a spot is, from 0 to 1, and
// hidden spots are brown with old polish.

uniform vec3 metal : source_color = vec3(0.82, 0.60, 0.29);
uniform vec3 tarnish : source_color = vec3(0.17, 0.095, 0.035);
uniform float shine = 0.34;

void fragment() {
	float hidden = clamp(UV.x, 0.0, 1.0);
	float open = 1.0 - smoothstep(0.2, 1.0, hidden);
	vec3 mirrored = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	// Pale vault above, dark arches at the horizon, and the floor's glow below.
	float sky = 0.75 * smoothstep(0.05, 0.75, mirrored.y) + 0.30 * smoothstep(-0.15, -0.8, mirrored.y);
	float arches = 0.16 * smoothstep(0.35, 0.9, sin(atan(mirrored.z, mirrored.x) * 5.0)) * (1.0 - smoothstep(0.1, 0.5, abs(mirrored.y)));
	float candles = pow(max(dot(mirrored, normalize(vec3(-0.6, 0.7, 0.4))), 0.0), 40.0) + 0.7 * pow(max(dot(mirrored, normalize(vec3(0.7, 0.6, -0.35))), 0.0), 60.0);
	ALBEDO = mix(tarnish, metal, open);
	METALLIC = 0.88;
	ROUGHNESS = mix(0.65, 0.28, open);
	SPECULAR = 0.6;
	EMISSION = metal * open * shine * (0.03 + sky + arches + 2.2 * candles);
}
