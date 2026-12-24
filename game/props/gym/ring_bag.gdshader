shader_type spatial;
// Leather that dents where it was hit. Bands of color run round it.

uniform vec3 leather : source_color = vec3(0.1, 0.11, 0.13);
uniform vec3 band : source_color = vec3(0.89, 0.34, 0.18);
uniform vec2 band_at = vec2(0.35, 0.6); // From and to, meters above the bottom.
uniform float seams = 6.0;
instance uniform vec4 dent = vec4(0.0); // Where, and how deep.

varying float height;
varying float round_it;
varying float pressed;

void vertex() {
	height = VERTEX.y;
	round_it = atan(VERTEX.x, VERTEX.z) / TAU;
	vec3 away = VERTEX - dent.xyz;
	pressed = exp(-dot(away, away) * 55.0) * dent.w;
	vec3 out_way = vec3(NORMAL.x, 0.0, NORMAL.z);
	VERTEX -= out_way * pressed;
	NORMAL = normalize(NORMAL + away * pressed * 110.0 * vec3(0.6, 1.0, 0.6));
}

void fragment() {
	float edge = fwidth(height);
	float inside = smoothstep(band_at.x - edge, band_at.x + edge, height) * (1.0 - smoothstep(band_at.y - edge, band_at.y + edge, height));
	float seam = abs(fract(round_it * seams + 0.5) - 0.5) / seams;
	float line = 1.0 - smoothstep(0.0012, 0.0012 + fwidth(round_it) * 1.5, seam);
	ALBEDO = mix(leather, band, inside) * (1.0 - 0.45 * line) * (1.0 - clamp(pressed * 5.0, 0.0, 0.35));
	ROUGHNESS = 0.42 + 0.2 * line;
	SPECULAR = 0.45;
}
