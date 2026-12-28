shader_type spatial;
// The polished floor of B15 in the light of its fires, which it mirrors. tools/inferno/b15_models.py worked out how much of it reaches each
// point: red, as a root of up to six, green the number of the nearest fire, with which it flickers, blue how light the metal is.

uniform sampler2D picture : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 dark : source_color = vec3(0.05);
uniform vec3 bright : source_color = vec3(0.6, 0.4, 0.2);
uniform float rough = 0.4;
uniform float bump = 0.5;
uniform float meters = 1.0;

varying vec3 world;

// The large openings: x and z of the middle, half the width and the height. The first four are in the south wall, then come two
// in the north rooms, two in the west wall and three in the east wall, as in data/finale/inferno_b15.json.
const vec4 MOUTHS[11] = vec4[11](vec4(-9.0, 28.43, 0.61, 2.65), vec4(-2.4545, 28.43, 0.61, 2.65), vec4(2.4545, 28.43, 0.61, 2.65), vec4(9.0, 28.43, 0.61, 2.65),
	vec4(-12.775, -4.48, 0.5, 2.5), vec4(12.775, -4.48, 0.5, 2.5), vec4(-17.43, 10.1786, 0.46, 2.05), vec4(-17.43, 17.4643, 0.46, 2.05), vec4(17.43, 6.5357, 0.46, 2.05), vec4(17.43, 13.8214, 0.46, 2.05), vec4(17.43, 21.1071, 0.46, 2.05));
const float AISLES[5] = float[5](9.95, 17.35, 6.25, 13.65, 21.05); // The middles of the aisles before the last five.

varying flat float fire;
varying float much;

float flicker(float own) {
	float t = TIME * (0.9 + own * 0.35) + own * 47.0;
	return 0.86 + 0.10 * sin(t * 6.1 + sin(t * 2.3) * 1.7) + 0.07 * sin(t * 11.7 + own * 9.0) + 0.06 * sin(t * 2.1);
}

void vertex() {
	much = COLOR.r * flicker(COLOR.g);
	fire = COLOR.g;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Fire seen in the floor from here in this direction: a blurred image of each opening.
vec3 mirrored(vec3 way) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 11; i++) {
		vec4 mouth = MOUTHS[i];
		bool side = i > 5;
		float along = side ? way.x : way.z;
		float gap_ = (side ? mouth.x - world.x : mouth.y - world.z);
		float t = gap_ / (abs(along) < 0.001 ? 0.001 : along);
		if (t < 0.0 || t > 24.0) {
			continue;
		}
		float off = abs(side ? world.z + way.z * t - mouth.y : world.x + way.x * t - mouth.x);
		float up = way.y * t / mouth.w;
		float soft = 0.05 + 0.10 * t;
		float much_ = smoothstep(mouth.z + soft, max(mouth.z - soft, -0.2), off) * smoothstep(1.0, 0.25, up) * min(1.0, mouth.z / soft + 0.3);
		if (side) { // Only along its aisle: the stacks stand before it elsewhere.
			much_ *= 1.0 - smoothstep(1.1, 1.3, abs(world.z - AISLES[i - 6]));
		}
		sum += much_ * mix(vec3(1.0, 0.42, 0.10), vec3(0.9, 0.12, 0.015), smoothstep(0.1, 0.8, up)) * flicker(fract(float(i) * 0.37));
	}
	return sum;
}

void fragment() {
	vec2 uv = UV / meters;
	vec3 grain = texture(picture, uv).rgb;
	vec3 n = texture(bumps, uv).rgb;
	float tone = clamp(COLOR.b, 0.0, 1.0);
	vec3 paint = mix(dark, bright, tone * tone * 0.8 + tone * 0.2) * (0.35 + 1.1 * grain);
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = bump;
	ALBEDO = paint;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	float light = clamp(much, 0.0, 1.0);
	light = light * light * 6.0 + 0.055; // Some of it is everywhere.
	// Red where little arrives and orange close by. Bumps catch it, and what is seen at a slant gleams.
	vec3 color = mix(vec3(1.0, 0.13, 0.025), vec3(1.0, 0.42, 0.13), smoothstep(0.05, 1.8, light));
	float slant = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float catch_ = 1.0 + (n.x + n.y - 1.0) * 1.6;
	EMISSION = 2.0 * color * light * catch_ * (paint * 2.2 + vec3(0.05, 0.035, 0.03) * (0.4 + tone) + slant * 0.12);
	vec3 eye = normalize(world - CAMERA_POSITION_WORLD);
	vec3 way = normalize(vec3(eye.x + (n.x - 0.5) * 0.06, max(-eye.y, 0.01), eye.z + (n.y - 0.5) * 0.06));
	EMISSION += mirrored(way) * mix(0.10, 0.75, slant) * (0.7 + 0.6 * grain.r);
}
