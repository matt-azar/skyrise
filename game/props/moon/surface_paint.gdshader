shader_type spatial;
// Everything built that stands outside: MoonSurfaceShape puts the paint in the corners.
// The ground throws sunlight back up at what faces it, which no other light here does.

uniform float day = 1.0; // 0 while it is night.
uniform float bounce = 1.0; // 0 for things in the dark.
uniform float dusty = 0.0; // How high dust clings, in meters above `foot`.
uniform float foot = -0.5;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;

varying vec3 place;
varying vec3 way;

void vertex() {
	place = VERTEX;
	way = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 color = pow(COLOR.rgb, vec3(2.2));
	float metal = UV.y > 1.0 ? 0.0 : UV.y;
	float rough = UV.x;
	if (dusty > 0.0) {
		vec2 uv = abs(way.x) > abs(way.z) ? place.zy : place.xy;
		vec3 worn = texture(detail, uv * vec2(0.37, 0.11)).rgb;
		float cling = clamp(1.0 - (place.y - foot) / dusty + (worn.b - 0.5) * 0.9, 0.0, 1.0);
		cling = cling * cling * 0.75 + smoothstep(0.55, 1.0, way.y) * 0.12;
		color = mix(color * (0.9 + 0.2 * worn.b), vec3(0.25, 0.24, 0.225), cling);
		rough = mix(rough, 1.0, cling);
		metal *= 1.0 - cling;
	}
	ALBEDO = color;
	ROUGHNESS = rough;
	METALLIC = metal * 0.7; // There is nothing but black sky to mirror.
	EMISSION = color * vec3(0.42, 0.405, 0.37) * bounce * day * (0.62 - 0.38 * normalize(way).y);
	if (UV.y > 1.0) EMISSION += color * (UV.y - 1.0);
}
