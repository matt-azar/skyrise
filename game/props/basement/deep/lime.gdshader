shader_type spatial;
// The lime on a cornerstone. The picture's alpha says how thick it is, and the points are pushed
// out by that. Rubbed, it goes in patches that spread from where the player rubs: it sinks until
// the stone behind hides it. Made by tools/assets/deep_cornerstone.py.

const float THICK = 0.052; // Where the alpha is 1, in meters.
const vec2 SIZE = vec2(1.07, 0.885);

uniform sampler2D lime : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float worn : hint_range(0.0, 1.0) = 0.0;
uniform vec2 from = vec2(0.5, 0.45); // Where the rubbing began, as in the picture.
uniform float turned : hint_range(0.0, 1.0) = 0.0; // 1 turns the picture left to right.

varying float edge;

vec2 there(vec2 uv) {
	return vec2(mix(uv.x, 1.0 - uv.x, step(0.5, turned)), uv.y);
}

// How thick it is, of 1. On top it ends raggedly.
float thick(float high, vec2 uv, float end) {
	float ragged = textureLod(lime, vec2(uv.x * 0.9 + 0.05, 0.4 + 0.1 * uv.y), 3.0).a;
	return high * smoothstep(0.0, 0.5, end * 2.0 - 1.45 * (1.0 - ragged));
}

// How far gone it is at a place: 0 whole, 1 all gone.
float gone(vec2 uv, float level) {
	float patches = textureLod(lime, vec2(uv.x * 0.7 + 0.15, fract(uv.y * 0.8 + 0.31)), 4.5).a;
	float grain = textureLod(lime, vec2(uv.y * 0.9, uv.x * 0.9), level).a;
	float reach = length((uv - from) * vec2(1.0, 0.85));
	return smoothstep(0.0, 0.16, worn * 1.75 - reach - patches * 0.45 - grain * 0.3);
}

void vertex() {
	vec2 uv = there(UV);
	edge = COLOR.r;
	float high = thick(textureLod(lime, uv, 1.0).a, uv, edge);
	float lost = gone(uv, 2.0);
	VERTEX += NORMAL * (high * THICK * (1.0 - lost) - lost * 0.03);
}

void fragment() {
	vec2 uv = there(UV);
	vec4 here = texture(lime, uv);
	float lost = gone(uv, 1.0);
	float high = thick(here.a, uv, edge) * (1.0 - lost);
	if (high < 0.03) {
		discard;
	}
	vec2 dot_ = vec2(1.0) / vec2(textureSize(lime, 0)) * 1.5;
	float right = texture(lime, uv + vec2(dot_.x, 0.0)).a - texture(lime, uv - vec2(dot_.x, 0.0)).a;
	float up = texture(lime, uv - vec2(0.0, dot_.y)).a - texture(lime, uv + vec2(0.0, dot_.y)).a;
	right *= mix(1.0, -1.0, step(0.5, turned));
	vec2 slope = vec2(right / (2.0 * dot_.x * SIZE.x), up / (2.0 * dot_.y * SIZE.y)) * THICK * 0.85;
	NORMAL_MAP = vec3(normalize(vec3(-slope, 1.0)).xy * 0.5 + 0.5, 1.0);

	// Where it has just broken off it is white.
	float fresh = smoothstep(0.02, 0.5, lost);
	ALBEDO = mix(here.rgb, vec3(0.62, 0.59, 0.52), fresh * 0.8);
	ALBEDO *= mix(0.55, 1.0, smoothstep(0.03, 0.14, high)); // Dark where it meets the stone.
	ROUGHNESS = mix(0.58, 0.95, fresh);
	SPECULAR = 0.45;
}
