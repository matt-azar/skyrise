shader_type spatial;
// A cask as it is raised: staves in a hoop, spread at the foot until a rope draws them in.
// UV is around and up. Staves past `count` are not there yet.
uniform float count = 18.0;
uniform float drawn : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
const float STAVES = 18.0;
const float TALL = 0.86;
varying float which;
varying vec2 grain;
varying float inner;

float radius(float up) {
	float shut = 0.3 * (0.84 + 0.16 * sin(3.14159 * up));
	float open = 0.3 * (0.84 + 0.16 * sin(1.5708 * (1.0 - up))) + 0.13 * (1.0 - up) * (1.0 - up);
	return mix(open, shut, drawn);
}

void vertex() {
	which = floor(COLOR.r * 255.0 + 0.5);
	inner = COLOR.g;
	float up = UV.y;
	float wide = UV.x; // -0.5 to 0.5 across the stave
	float swell = 0.86 + 0.14 * sin(3.14159 * up);
	float angle = TAU * (which + 0.5 + wide * mix(swell * 0.98, 0.985, drawn)) / STAVES;
	float far = radius(up) - inner * 0.018;
	vec3 way = vec3(sin(angle), 0.0, cos(angle));
	float here = step(which + 0.5, count);
	VERTEX = (way * far + vec3(0.0, up * TALL, 0.0)) * here;
	float slope = (radius(up + 0.02) - radius(up - 0.02)) / (0.04 * TALL);
	NORMAL = normalize(vec3(way.x, -slope, way.z)) * (1.0 - 2.0 * inner);
	grain = vec2(wide * 0.09 + which * 0.137, up * 0.5 + which * 0.31);
}

void fragment() {
	vec3 plank = texture(wood, grain.yx * 1.6).rgb;
	float own = fract(which * 0.618);
	ALBEDO = plank * mix(0.75, 1.1, own) * vec3(1.0, 0.92, 0.8) * mix(1.0, 0.55, inner);
	ROUGHNESS = 0.82;
}
