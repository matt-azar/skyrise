shader_type spatial;
// Record sleeves in a bin. The first custom number picks the cover on the sheet.

uniform sampler2D covers : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

varying vec3 way;
varying vec2 place;
varying flat float which;

void vertex() {
	way = NORMAL;
	place = vec2(VERTEX.x / 0.31 + 0.5, 0.5 - VERTEX.y / 0.31);
	which = INSTANCE_CUSTOM.r;
}

void fragment() {
	vec3 card = vec3(0.70, 0.65, 0.55);
	if (which > 15.5) {
		card = vec3(0.78, 0.74, 0.65);
	} else if (way.z > 0.5) {
		vec2 cell = vec2(mod(which, 4.0), floor(which / 4.0));
		card = textureGrad(covers, (cell + clamp(place, 0.006, 0.994)) / 4.0, dFdx(place) / 4.0, dFdy(place) / 4.0).rgb;
	} else if (way.z < -0.5) {
		card *= 0.75 + 0.25 * step(0.4, fract(place.y * 9.0)) + 0.25 * step(0.8, place.x);
	}
	ALBEDO = card;
	ROUGHNESS = 0.5;
	EMISSION = card * 0.05;
}
