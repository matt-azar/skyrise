shader_type spatial;
// The face of a stone being carved, raised from a grid of heights.

uniform sampler2D relief : filter_linear, repeat_disable;
uniform sampler2D lines : filter_linear, repeat_disable;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wide = 0.42;
uniform float deep = 0.085;
uniform float charcoal = 0.0;

varying vec2 spot;

float at(vec2 p) {
	return textureLod(relief, p, 0.0).r;
}

void vertex() {
	spot = vec2(VERTEX.x / wide + 0.5, 0.5 - VERTEX.y / wide);
	vec2 rim = step(vec2(0.4995), abs(spot - 0.5));
	VERTEX.z = at(spot) * deep * (1.0 - max(rim.x, rim.y)); // The rim folds back to make the block's sides.
}

void fragment() {
	const float STEP = 1.0 / 128.0;
	float here = at(spot);
	float l = at(spot - vec2(STEP, 0.0)), r = at(spot + vec2(STEP, 0.0)), u = at(spot - vec2(0.0, STEP)), d = at(spot + vec2(0.0, STEP));
	vec2 slope = vec2(r - l, u - d) * deep / (2.0 * STEP * wide);
	vec2 rim = abs(spot - 0.5);
	vec3 normal = normalize(vec3(-slope, 1.0));
	if (max(rim.x, rim.y) > 0.4905) {
		normal = rim.x > rim.y ? vec3(sign(spot.x - 0.5), 0.0, 0.0) : vec3(0.0, sign(0.5 - spot.y), 0.0);
	}
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normal, 0.0)).xyz);
	const float W = 0.028;
	float around = (at(spot + vec2(W, 0.0)) + at(spot - vec2(W, 0.0)) + at(spot + vec2(0.0, W)) + at(spot - vec2(0.0, W))) * 0.25;
	float hollow = clamp((around - here) * 2.6, -0.25, 0.6);
	vec3 color = texture(stone, spot * 0.34).rgb;
	float fresh = smoothstep(0.995, 0.96, here);
	color = mix(color * 0.86, color * 1.1 + 0.03, fresh) * (1.0 - hollow * 0.75);
	color = mix(color, vec3(0.09, 0.085, 0.08), texture(lines, spot).r * charcoal * 0.85 * (1.0 - fresh * 0.7));
	ALBEDO = color;
	AO = 1.0 - max(hollow, 0.0) * 0.8;
	ROUGHNESS = 0.92;
}
