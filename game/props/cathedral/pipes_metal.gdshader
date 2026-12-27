shader_type spatial;
// Organ metal. There are no reflections indoors, so the cathedral it would mirror is painted:
// candlelight low down, pale arches at eye level and blue dusk above. That makes the pipes shine as you walk by.

uniform vec3 tint : source_color = vec3(0.74, 0.76, 0.8);
uniform float shine = 0.42;
uniform float diffuse = 0.55;
uniform float roughness = 0.3;
// Lead and tin in equal parts freeze into spots. 0 is a plain sheet.
uniform float spots = 0.0;
uniform float spot_size = 62.0;

varying vec3 place;
varying float own;

void vertex() {
	vec3 stretch = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	place = VERTEX * stretch;
	own = fract(UV.x * 7.3 + sin(dot(MODEL_MATRIX[3].xyz, vec3(41.3, 11.7, 27.1))) * 43.7);
	place += own * 13.0;
}

float cells(vec2 at) {
	vec2 base = floor(at);
	float near = 1.0;
	float next = 1.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cell = floor(base + vec2(float(x), float(y)) + 0.5);
			vec2 spot = cell + 0.5 + 0.42 * sin(6.283 * fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5));
			float far = distance(at, spot);
			if (far < near) {
				next = near;
				near = far;
			} else {
				next = min(next, far);
			}
		}
	}
	return smoothstep(0.0, 0.5, next - near);
}

void fragment() {
	vec3 metal = tint * mix(0.86, 1.06, own);
	if (spots > 0.0) {
		vec2 sheet = vec2(place.x + place.z, place.y);
		metal *= mix(1.0, mix(0.8, 1.1, cells(sheet * spot_size)), spots);
	}
	vec3 way = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float round_about = atan(way.x, way.z);
	float level = 1.0 - smoothstep(0.05, 0.75, abs(way.y - 0.08));
	float arches = smoothstep(0.35, 0.8, 0.5 + 0.5 * sin(round_about * 5.0 + 0.6 * own)) * level;
	vec3 room = mix(vec3(0.3, 0.14, 0.05), vec3(0.05, 0.08, 0.24), smoothstep(-0.45, 0.5, way.y));
	room += vec3(0.62, 0.53, 0.44) * arches;
	ALBEDO = metal * diffuse;
	METALLIC = 0.3;
	ROUGHNESS = roughness;
	EMISSION = room * metal * shine * 0.55;
}
