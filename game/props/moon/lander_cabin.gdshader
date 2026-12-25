shader_type spatial;
// The inside of Katydid. Corners are as in lander_hull.gdshader.

uniform float lamps = 1.0;

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = UV.x;
	METALLIC = UV.y * 0.4;
	SPECULAR = 0.35;
	EMISSION = COLOR.rgb * step(0.5, UV2.x) * 2.0 * lamps;
}
