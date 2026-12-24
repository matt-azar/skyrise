shader_type spatial;
// Small wooden and woven things: the points' colors, with some grain.

uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform float glow = 0.05;

varying vec3 local;
varying vec3 facing;

void vertex() {
	local = VERTEX;
	facing = abs(NORMAL);
}

void fragment() {
	float wood = facing.y > facing.x && facing.y > facing.z ? texture(grain, local.xz * 0.8).r : texture(grain, (local.xy + local.zy) * 0.8).r;
	ALBEDO = COLOR.rgb * (0.55 + 1.2 * wood);
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	EMISSION = COLOR.rgb * glow;
}
