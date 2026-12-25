shader_type spatial;
// A hospital wall: glazed tile with a cobalt line along its top, and plaster above.

uniform sampler2D tile : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tile_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tile_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ground = 156.0; // The floor's height in the world: level 39.
uniform float dado = 1.4; // A whole number of tiles, which are 0.1 high.
uniform vec3 glaze : source_color = vec3(0.95, 0.9, 0.78);
uniform vec3 line : source_color = vec3(0.09, 0.19, 0.5);
uniform vec3 above : source_color = vec3(0.87, 0.8, 0.65);
varying vec3 at;
varying vec3 way;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at.y -= ground;
	way = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	bool side = abs(way.x) > abs(way.z);
	vec2 uv = (side ? vec2(-at.z * sign(way.x), -at.y) : vec2(at.x * sign(way.z), -at.y)) * 0.625;
	float low = 1.0 - smoothstep(dado - 0.002, dado + 0.002, at.y);
	float band = low * smoothstep(dado - 0.102, dado - 0.098, at.y);
	float foot = 1.0 - smoothstep(0.098, 0.102, at.y);
	vec3 tiled = texture(tile, uv).rgb * mix(glaze, line, max(band, foot));
	float worn = texture(tile, uv * 0.13).g;
	ALBEDO = mix(above * mix(0.94, 1.03, worn), tiled, low);
	ROUGHNESS = mix(0.82, texture(tile_rough, uv).r, low);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(tile_normal, uv).rgb, low);
	vec3 across = side ? vec3(0.0, 0.0, -sign(way.x)) : vec3(sign(way.z), 0.0, 0.0);
	TANGENT = normalize((VIEW_MATRIX * vec4(across, 0.0)).xyz);
	BINORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	NORMAL_MAP_DEPTH = 0.6;
}
