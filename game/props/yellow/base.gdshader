shader_type spatial;
render_mode unshaded;
// The vinyl strip along the foot of the walls, columns and panels. See base.gdshaderinc.

#include "res://game/props/yellow/light.gdshaderinc"
#include "res://game/props/yellow/base.gdshaderinc"

uniform sampler2D stains : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.29, 0.227, 0.149);

varying vec3 world;
varying vec3 out_of;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_of = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float along = abs(out_of.x) > 0.5 ? world.z : world.x;
	ALBEDO = base_strip(world, out_of, along, world.y - ground, max(fwidth(along), 0.0002), normalize(world - CAMERA_POSITION_WORLD), color, stains);
}
