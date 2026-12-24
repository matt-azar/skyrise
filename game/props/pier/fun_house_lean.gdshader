shader_type spatial;
// A picture fixed to the tilted room, which leans up toward the east by `lean`.
uniform sampler2D picture : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float size = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float lean = 0.191986;
varying vec3 at;
varying vec3 way;

vec3 straighten(vec3 v) {
	return vec3(v.x * cos(lean) + v.y * sin(lean), v.y * cos(lean) - v.x * sin(lean), v.z);
}

void vertex() {
	at = straighten((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz) * size;
	way = abs(straighten(MODEL_NORMAL_MATRIX * NORMAL));
}

void fragment() {
	vec2 uv = way.y > max(way.x, way.z) ? at.zx : (way.x > way.z ? vec2(at.z, -at.y) : vec2(at.x, -at.y));
	ALBEDO = texture(picture, uv).rgb * tint.rgb;
	ROUGHNESS = 0.8;
}
