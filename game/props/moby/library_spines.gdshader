shader_type spatial;
// The backs of many books, drawn as one mesh. Each copy has its cloth in its color,
// and in its custom data which of the 32 backs it wears and how worn it is.

uniform sampler2D spines : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 gilt : source_color = vec3(0.78, 0.6, 0.28);
uniform vec3 paper : source_color = vec3(0.72, 0.64, 0.46);

varying flat vec3 cloth;
varying flat vec2 cell;
varying flat float worn;
varying vec3 along;

void vertex() {
	cloth = COLOR.rgb;
	float number = floor(INSTANCE_CUSTOM.x * 32.0);
	cell = vec2(mod(number, 8.0), floor(number / 8.0));
	worn = INSTANCE_CUSTOM.y;
	along = normalize((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
}

void fragment() {
	// UV.x is 0 to 1 across the back, 2 on a board and 3 on the leaves.
	vec3 color = cloth;
	float shine = 0.0;
	if (UV.x < 1.5) {
		vec2 at = (cell + vec2(clamp(UV.x, 0.04, 0.96), clamp(1.0 - UV.y, 0.01, 0.99))) / vec2(8.0, 4.0);
		vec4 back = texture(spines, at);
		color *= back.rgb * 1.3;
		color = mix(color, gilt, back.a * (1.0 - worn * 0.7));
		shine = back.a;
		NORMAL = normalize(NORMAL + along * (UV.x - 0.5) * 1.3);
		color *= 1.0 - 0.45 * pow(abs(UV.x - 0.5) * 2.0, 6.0);
	} else if (UV.x > 2.5) {
		color = paper * (0.75 + 0.25 * fract(sin(floor(UV.y * 60.0) * 91.7) * 437.5));
	}
	ALBEDO = color;
	ROUGHNESS = mix(0.75, 0.42, shine);
	METALLIC = shine * 0.5;
}
