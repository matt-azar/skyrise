shader_type spatial;
// Frost on ground that has never seen the sun. Each grain faces its own way, so a lamp makes some
// of them flash and others as it moves. For a while after the lamp goes out they give its light back.
render_mode ambient_light_disabled, specular_disabled, depth_draw_never;

uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D near_map; // Not used here
uniform vec3 middle;
uniform float day = 1.0;
uniform float earthlit = 0.0;
uniform float solid = 0.0; // 1 for the snowman, which has no thin places.
uniform float reach = 13.0; // Where the patch ends, in meters from its middle.
instance uniform float after = 0.0; // How much of the lamp's light is left in it.

varying vec3 place;
varying vec3 shape;
varying vec2 out_from;
varying float cover;

vec3 hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - middle;
	shape = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	out_from = VERTEX.xz;
}

void fragment() {
	vec3 fine = texture(detail, place.xz / 2.7).rgb;
	vec3 broad = texture(detail, place.xz / 17.0).rgb;
	cover = mix(clamp(1.25 - length(out_from) / reach + (broad.b - 0.5) * 1.5 + (fine.b - 0.5) * 0.7, 0.0, 1.0), 1.0, solid);
	vec3 n = normalize(normalize(shape) + vec3(fine.r - 0.5, 0.0, fine.g - 0.5) * mix(0.7, 0.25, solid));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = mix(vec3(0.34, 0.37, 0.41), vec3(0.70, 0.76, 0.84), cover);
	ALPHA = mix(smoothstep(0.05, 0.7, cover) * 0.92, 1.0, solid);
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * vec3(0.012, 0.016, 0.024);
	if (after > 0.002) {
		vec3 cell = floor(place * 19.0);
		vec3 luck = hash3(cell);
		vec3 from = fract(place * 19.0) - 0.25 - 0.5 * hash3(cell + 5.0);
		float spark = step(0.80, luck.x) * smoothstep(0.24, 0.03, length(from));
		float pulse = 0.55 + 0.45 * sin(TIME * (0.6 + 2.2 * luck.y) + luck.z * 40.0);
		EMISSION += cover * after * (vec3(0.35, 0.75, 1.0) * spark * pulse * (0.4 + 2.2 * luck.z * luck.z) + vec3(0.010, 0.028, 0.045));
	}
}

void light() {
	if (!LIGHT_IS_DIRECTIONAL) {
		float in_light = max(dot(NORMAL, LIGHT), 0.0);
		DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * in_light / PI * 1.5;
		vec3 half_way = normalize(LIGHT + VIEW);
		float shine = 0.0;
		for (int i = 0; i < 2; i++) {
			float size = i == 0 ? 26.0 : 71.0;
			vec3 luck = hash3(floor(place * size) + float(i) * 9.0);
			vec3 facet = normalize(NORMAL * 1.1 + (luck * 2.0 - 1.0));
			vec3 from = fract(place * size) - 0.5;
			shine += pow(max(dot(facet, half_way), 0.0), 260.0) * smoothstep(0.5, 0.2, length(from)) * (i == 0 ? 60.0 : 30.0);
		}
		DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * shine * cover * (0.7 + 0.6 * hash3(floor(place * 26.0)).zxy);
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * max(dot(NORMAL, LIGHT), 0.0) / PI * earthlit * 0.6;
	}
}
